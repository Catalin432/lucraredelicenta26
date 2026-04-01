import 'package:shared_preferences/shared_preferences.dart';

class AuthStorage {
  static const _tokenKey = 'auth_token';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _preferences() async {
    final existing = _prefs;
    if (existing != null) {
      return existing;
    }
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    return prefs;
  }

  Future<String?> getToken() async {
    final prefs = await _preferences();
    return prefs.getString(_tokenKey);
  }

  Future<void> setToken(String token) async {
    final prefs = await _preferences();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await _preferences();
    await prefs.remove(_tokenKey);
  }
}
