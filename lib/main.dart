import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'auth_flow.dart';
import 'data/nutrition_history.dart';
import 'data/demo_history.dart';
import 'models/nutrition_plan.dart';
import 'models/user_entries.dart';
import 'screens/home_screen.dart';
import 'screens/journal_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/progress_screen.dart';
import 'storage/app_storage.dart';
import 'storage/auth_storage.dart';
import 'theme/app_theme.dart';
import 'widgets/app_bottom_nav.dart';
import 'models/user_profile.dart';
import 'network/backend_client.dart';

const String backendBaseUrl = String.fromEnvironment(
  'BACKEND_URL',
  defaultValue: 'http://localhost:4000',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = AppStorage();
  final authStorage = AuthStorage();
  final backend = BackendClient(
    baseUrl: backendBaseUrl,
    authStorage: authStorage,
  );

  var initialState = await storage.loadState();
  initialState = seedDemoDataIfNeeded(initialState);
  final token = await authStorage.getToken();
  if (token != null && token.isNotEmpty) {
    try {
      final remoteState = await backend.fetchState();
      if (remoteState != null) {
        initialState = seedDemoDataIfNeeded(remoteState);
      }
    } catch (_) {}
  }

  runApp(
    NutriTrackApp(
      storage: storage,
      initialState: initialState,
      backend: backend,
    ),
  );
}

class NutriTrackApp extends StatelessWidget {
  final AppStorage storage;
  final AppState initialState;
  final BackendClient backend;

  const NutriTrackApp({
    super.key,
    required this.storage,
    required this.initialState,
    required this.backend,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NutriTrack',
      theme: buildAppTheme(),
      home: initialState.plan == null
          ? AuthFlow(
              backend: backend,
              onFinished: (plan, profile, answers, overrideState) => AppShell(
                plan: plan,
                storage: storage,
                backend: backend,
                initialState: overrideState ?? initialState,
                profile: profile,
                questionnaireAnswers: answers,
              ),
            )
          : AppShell(
              plan: initialState.plan!,
              storage: storage,
              backend: backend,
              initialState: initialState,
            ),
    );
  }
}

class AppShell extends StatefulWidget {
  final NutritionPlan plan;
  final AppStorage storage;
  final BackendClient backend;
  final AppState? initialState;
  final UserProfile? profile;
  final Map<String, String>? questionnaireAnswers;

  const AppShell({
    super.key,
    required this.plan,
    required this.storage,
    required this.backend,
    this.initialState,
    this.profile,
    this.questionnaireAnswers,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  late NutritionPlan _plan;
  late List<WeightEntry> _weights;
  late List<WorkoutEntry> _workouts;
  late List<DailyNutritionEntry> _nutritionEntries;
  late List<MealEntry> _mealEntries;
  UserProfile? _profile;
  late Map<String, String> _questionnaireAnswers;
  Uint8List? _profileImageBytes;
  DateTime? _lastSync;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialState;
    final hasSavedPlan = initial?.plan != null;
    _plan = initial?.plan ?? widget.plan;
    _weights = hasSavedPlan ? (initial?.weights ?? []) : [];
    _workouts = hasSavedPlan ? (initial?.workouts ?? []) : [];
    _nutritionEntries = hasSavedPlan ? (initial?.nutritionEntries ?? []) : [];
    _mealEntries = hasSavedPlan ? (initial?.mealEntries ?? []) : [];
    _profile = hasSavedPlan ? initial?.profile : widget.profile;
    _questionnaireAnswers = hasSavedPlan
        ? (initial?.questionnaireAnswers ?? {})
        : (widget.questionnaireAnswers ?? {});
    _profileImageBytes = hasSavedPlan ? initial?.profileImage : null;
    _lastSync = hasSavedPlan ? initial?.lastSync : null;
    final displayName = _preferredDisplayName(_profile, _plan.displayName);
    if (displayName != _plan.displayName) {
      _plan = _plan.copyWith(displayName: displayName);
    }

    final today = DateTime.now();
    if (_weights.isEmpty) {
      _weights = [
        WeightEntry(
          date: DateTime(today.year, today.month, today.day),
          weight: _plan.weightKg.toDouble(),
        ),
      ];
    }
    _persistState();
  }

  void _updateGoals(MacroGoals goals) {
    setState(() {
      _plan = _plan.copyWith(
        caloriesGoal: goals.calories,
        proteinGrams: goals.protein,
        carbsGrams: goals.carbs,
        fatsGrams: goals.fats,
      );
    });
    _persistState();
  }

  void _updatePlan(NutritionPlan plan) {
    setState(() {
      _plan = plan;
    });
    _persistState();
  }

  void _updateProfileImage(Uint8List imageBytes) {
    setState(() {
      _profileImageBytes = imageBytes;
    });
    _persistState();
  }

  void _addWeightEntry(WeightEntry entry) {
    final key = _dateKey(entry.date);
    final index = _weights.indexWhere((weight) => _dateKey(weight.date) == key);
    setState(() {
      if (index >= 0) {
        _weights[index] = entry;
      } else {
        _weights.add(entry);
      }
      _plan = _plan.copyWith(weightKg: entry.weight.round());
    });
    _persistState();
  }

  void _addNutritionDelta(NutritionDelta delta) {
    final now = DateTime.now();
    final key = _dateKey(now);
    final index = _nutritionEntries.indexWhere(
      (entry) => _dateKey(entry.date) == key,
    );
    setState(() {
      if (index >= 0) {
        final current = _nutritionEntries[index];
        _nutritionEntries[index] = current.copyWith(
          calories: current.calories + delta.calories,
          protein: current.protein + delta.protein,
          carbs: current.carbs + delta.carbs,
          fats: current.fats + delta.fats,
        );
      } else {
        _nutritionEntries.add(
          DailyNutritionEntry(
            date: key,
            calories: delta.calories,
            protein: delta.protein,
            carbs: delta.carbs,
            fats: delta.fats,
          ),
        );
      }
    });
    _persistState();
  }

  void _addMealEntry(MealEntry entry) {
    setState(() {
      _mealEntries.add(entry);
      _syncNutritionForDate(entry.dateTime);
    });
    _persistState();
  }

  void _updateMealEntry({
    required MealEntry original,
    required MealEntry updated,
  }) {
    final index = _mealEntries.indexWhere(
      (meal) =>
          identical(meal, original) ||
          (meal.dateTime == original.dateTime &&
              meal.title == original.title &&
              meal.subtitle == original.subtitle &&
              meal.mealType == original.mealType &&
              meal.calories == original.calories &&
              meal.protein == original.protein &&
              meal.carbs == original.carbs &&
              meal.fats == original.fats),
    );
    if (index < 0) {
      return;
    }

    setState(() {
      _mealEntries[index] = updated;
      _syncNutritionForDate(original.dateTime);
      if (_dateKey(original.dateTime) != _dateKey(updated.dateTime)) {
        _syncNutritionForDate(updated.dateTime);
      }
    });
    _persistState();
  }

  void _deleteMealEntry(MealEntry entry) {
    setState(() {
      _mealEntries.remove(entry);
      _syncNutritionForDate(entry.dateTime);
    });
    _persistState();
  }

  void _syncNutritionForDate(DateTime date) {
    final key = _dateKey(date);
    final mealsForDay =
        _mealEntries.where((meal) => _dateKey(meal.dateTime) == key);
    final calories =
        mealsForDay.fold<int>(0, (sum, meal) => sum + meal.calories);
    final protein = mealsForDay.fold<int>(0, (sum, meal) => sum + meal.protein);
    final carbs = mealsForDay.fold<int>(0, (sum, meal) => sum + meal.carbs);
    final fats = mealsForDay.fold<int>(0, (sum, meal) => sum + meal.fats);
    final index =
        _nutritionEntries.indexWhere((entry) => _dateKey(entry.date) == key);

    if (calories == 0 && protein == 0 && carbs == 0 && fats == 0) {
      if (index >= 0) {
        _nutritionEntries.removeAt(index);
      }
      return;
    }

    final entry = DailyNutritionEntry(
      date: key,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fats: fats,
    );
    if (index >= 0) {
      _nutritionEntries[index] = entry;
    } else {
      _nutritionEntries.add(entry);
    }
  }

  void _persistState() {
    final syncedAt = DateTime.now();
    _lastSync = syncedAt;
    final state = AppState(
      plan: _plan,
      profile: _profile,
      questionnaireAnswers: _questionnaireAnswers,
      weights: _weights,
      workouts: _workouts,
      nutritionEntries: _nutritionEntries,
      mealEntries: _mealEntries,
      profileImage: _profileImageBytes,
      lastSync: syncedAt,
    );

    unawaited(
      widget.storage.saveState(state),
    );
    unawaited(
      widget.backend.saveState(state).catchError((_) {}),
    );
  }

  Route<void> _authFlowRoute() {
    return MaterialPageRoute<void>(
      builder: (_) => AuthFlow(
        backend: widget.backend,
        onFinished: (plan, profile, answers, overrideState) => AppShell(
          plan: plan,
          storage: widget.storage,
          backend: widget.backend,
          initialState: overrideState,
          profile: profile,
          questionnaireAnswers: answers,
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await widget.backend.logout();
    await widget.storage.clearState();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(_authFlowRoute(), (_) => false);
  }

  Future<void> _deleteAccount() async {
    await widget.backend.deleteAccount();
    await widget.storage.clearState();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(_authFlowRoute(), (_) => false);
  }

  DateTime _dateKey(DateTime date) => DateTime(date.year, date.month, date.day);

  String _preferredDisplayName(UserProfile? profile, String currentName) {
    final normalizedCurrent = currentName.trim();
    if (normalizedCurrent.isNotEmpty &&
        normalizedCurrent.toLowerCase() != 'user') {
      return normalizedCurrent;
    }
    final first = profile?.firstName?.trim() ?? '';
    final last = profile?.lastName?.trim() ?? '';
    final combined = [first, last].where((part) => part.isNotEmpty).join(' ');
    if (combined.isNotEmpty) {
      return combined;
    }
    final username = profile?.username?.trim() ?? '';
    if (username.isNotEmpty) {
      return username;
    }
    return normalizedCurrent.isEmpty ? 'User' : normalizedCurrent;
  }

  WeightEntry? _latestWeight() {
    if (_weights.isEmpty) {
      return null;
    }
    final sorted = [..._weights]..sort((a, b) => a.date.compareTo(b.date));
    return sorted.last;
  }

  DailyNutritionEntry _todayNutrition() {
    final now = DateTime.now();
    final key = _dateKey(now);
    final effectiveEntries =
        mergedNutritionEntries(_nutritionEntries, _mealEntries);
    return effectiveEntries.firstWhere(
      (entry) => _dateKey(entry.date) == key,
      orElse: () => DailyNutritionEntry(
        date: key,
        calories: 0,
        protein: 0,
        carbs: 0,
        fats: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final latestWeight = _latestWeight();
    final todayEntry = _todayNutrition();
    final pages = [
      HomeScreen(
        plan: _plan,
        latestWeight: latestWeight,
        onUpdateGoals: _updateGoals,
        onAddWeight: _addWeightEntry,
        todayEntry: todayEntry,
        onAddNutrition: _addNutritionDelta,
        onAddMeal: _addMealEntry,
        onOpenJournal: () => setState(() => _index = 1),
        onOpenProgress: () => setState(() => _index = 2),
        onAnalyzeMealImage: ({
          required List<int> imageBytes,
          required String fileName,
        }) =>
            widget.backend.analyzeMealImage(
          imageBytes: imageBytes,
          fileName: fileName,
        ),
      ),
      JournalScreen(
        meals: _mealEntries,
        nutritionEntries: _nutritionEntries,
        calorieGoal: _plan.caloriesGoal,
        onUpdateMeal: (original, updated) => _updateMealEntry(
          original: original,
          updated: updated,
        ),
        onDeleteMeal: _deleteMealEntry,
      ),
      ProgressScreen(
        plan: _plan,
        weightEntries: _weights,
        nutritionEntries: _nutritionEntries,
        meals: _mealEntries,
      ),
      ProfileScreen(
        plan: _plan,
        currentWeight: latestWeight?.weight ?? _plan.weightKg.toDouble(),
        profileImageBytes: _profileImageBytes,
        email: _profile?.email,
        onUpdatePlan: _updatePlan,
        onUpdateProfileImage: _updateProfileImage,
        onLogout: _logout,
        onDeleteAccount: _deleteAccount,
      ),
    ];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF7F8FC), Color(0xFFEFF2F7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: IndexedStack(
          index: _index,
          children: pages,
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (index) => setState(() => _index = index),
      ),
    );
  }
}
