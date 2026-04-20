import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/analyzed_meal.dart';
import '../models/user_profile.dart';
import '../storage/auth_storage.dart';
import '../storage/state_codec.dart';
import '../storage/app_storage.dart';

class BackendClient {
  final String baseUrl;
  final AuthStorage authStorage;

  const BackendClient({
    required this.baseUrl,
    required this.authStorage,
  });

  Future<void> clearSession() async {
    await authStorage.clearToken();
  }

  Future<void> logout() async {
    await authStorage.clearToken();
  }

  Future<void> register({
    required String email,
    required String password,
    String? username,
    String? firstName,
    String? lastName,
  }) async {
    final uri = Uri.parse('$baseUrl/auth/register');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response));
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final token = payload['token'] as String?;
    if (token == null || token.isEmpty) {
      throw Exception('Server returned no token.');
    }
    await authStorage.setToken(token);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl/auth/login');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response));
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final token = payload['token'] as String?;
    if (token == null || token.isEmpty) {
      throw Exception('Server returned no token.');
    }
    await authStorage.setToken(token);
  }

  Future<AppState?> fetchState() async {
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    final uri = Uri.parse('$baseUrl/state');
    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 401) {
      await authStorage.clearToken();
      return null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response));
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final stateRaw = payload['state'];
    if (stateRaw == null) {
      return null;
    }
    final state = appStateFromJson(Map<String, dynamic>.from(stateRaw));
    final profile = await _fetchProfile(token);
    if (profile == null && state.profile != null) {
      return state;
    }

    return AppState(
      plan: state.plan,
      profile: _mergeProfile(state.profile, profile),
      questionnaireAnswers: state.questionnaireAnswers,
      weights: state.weights,
      workouts: state.workouts,
      nutritionEntries: state.nutritionEntries,
      mealEntries: state.mealEntries,
      profileImage: state.profileImage,
      lastSync: state.lastSync,
    );
  }

  Future<void> saveState(AppState state) async {
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      return;
    }

    final uri = Uri.parse('$baseUrl/state');
    final response = await http.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'state': appStateToJson(state),
      }),
    );

    if (response.statusCode == 401) {
      await authStorage.clearToken();
      return;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response));
    }
  }

  Future<AnalyzedMeal> analyzeMealImage({
    required List<int> imageBytes,
    required String fileName,
  }) async {
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('You must be logged in to analyze meals.');
    }

    final uri = Uri.parse('$baseUrl/logmeal/analyze-meal');
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'fileName': fileName,
        'imageBase64': base64Encode(imageBytes),
      }),
    );

    if (response.statusCode == 401) {
      await authStorage.clearToken();
      throw Exception('Session expired. Please log in again.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response));
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final meal = payload['meal'];
    if (meal is! Map<String, dynamic>) {
      throw Exception('Server returned an invalid meal analysis response.');
    }

    return AnalyzedMeal.fromMap(meal);
  }

  Future<void> deleteAccount() async {
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      await authStorage.clearToken();
      return;
    }

    final uri = Uri.parse('$baseUrl/me');
    final response = await http.delete(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 401 || response.statusCode == 404) {
      await authStorage.clearToken();
      return;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_errorMessage(response));
    }

    await authStorage.clearToken();
  }

  String _errorMessage(http.Response response) {
    try {
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final error = payload['error'];
      if (error is String && error.isNotEmpty) {
        return error;
      }
      final message = payload['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
      return response.body;
    } catch (_) {
      return 'Server error (${response.statusCode}).';
    }
  }

  Future<UserProfile?> _fetchProfile(String token) async {
    final uri = Uri.parse('$baseUrl/me');
    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    try {
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final user = payload['user'];
      if (user is! Map<String, dynamic>) {
        return null;
      }

      return UserProfile(
        username: user['username'] as String?,
        firstName: user['first_name'] as String?,
        lastName: user['last_name'] as String?,
        email: user['email'] as String?,
        passwordHash: null,
        isGuest: false,
        createdAt: user['created_at'] == null
            ? null
            : DateTime.tryParse(user['created_at'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  UserProfile? _mergeProfile(UserProfile? local, UserProfile? remote) {
    if (local == null) {
      return remote;
    }
    if (remote == null) {
      return local;
    }
    return UserProfile(
      username: _firstNonEmpty(remote.username, local.username),
      firstName: _firstNonEmpty(remote.firstName, local.firstName),
      lastName: _firstNonEmpty(remote.lastName, local.lastName),
      email: _firstNonEmpty(remote.email, local.email),
      passwordHash: local.passwordHash,
      isGuest: local.isGuest && remote.isGuest,
      createdAt: remote.createdAt ?? local.createdAt,
    );
  }

  String? _firstNonEmpty(String? primary, String? fallback) {
    final first = primary?.trim();
    if (first != null && first.isNotEmpty) {
      return first;
    }
    final second = fallback?.trim();
    if (second != null && second.isNotEmpty) {
      return second;
    }
    return null;
  }
}
