import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/nutrition_plan.dart';
import '../models/user_entries.dart';
import '../models/user_profile.dart';

class AppState {
  final NutritionPlan? plan;
  final UserProfile? profile;
  final Map<String, String> questionnaireAnswers;
  final List<WeightEntry> weights;
  final List<WorkoutEntry> workouts;
  final List<DailyNutritionEntry> nutritionEntries;
  final List<MealEntry> mealEntries;
  final Uint8List? profileImage;
  final DateTime? lastSync;

  const AppState({
    required this.plan,
    required this.profile,
    required this.questionnaireAnswers,
    required this.weights,
    required this.workouts,
    required this.nutritionEntries,
    required this.mealEntries,
    required this.profileImage,
    required this.lastSync,
  });
}

class AppStorage {
  static const _planKey = 'plan';
  static const _profileKey = 'user_profile';
  static const _answersKey = 'questionnaire_answers';
  static const _weightsKey = 'weights';
  static const _workoutsKey = 'workouts';
  static const _nutritionKey = 'nutrition_entries';
  static const _mealsKey = 'meal_entries';
  static const _profileImageKey = 'profile_image';
  static const _lastSyncKey = 'last_sync';

  static const _dbName = 'nutritrack.db';
  static const _planTable = 'plan';
  static const _profileTable = 'user_profile';
  static const _answersTable = 'questionnaire_answers';
  static const _weightsTable = 'weights';
  static const _workoutsTable = 'workouts';
  static const _nutritionTable = 'nutrition_entries';
  static const _mealsTable = 'meal_entries';
  static const _metaTable = 'meta';
  static const _planRowId = 1;

  Database? _db;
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

  Future<Database> _database() async {
    final existing = _db;
    if (existing != null) {
      return existing;
    }
    final basePath = await getDatabasesPath();
    final dbPath = '$basePath/$_dbName';
    final db = await openDatabase(
      dbPath,
      version: 4,
      onCreate: (db, version) async {
        await db.execute(
          '''
          CREATE TABLE $_planTable (
            id INTEGER PRIMARY KEY,
            caloriesGoal INTEGER NOT NULL,
            proteinGrams INTEGER NOT NULL,
            carbsGrams INTEGER NOT NULL,
            fatsGrams INTEGER NOT NULL,
            displayName TEXT NOT NULL,
            sex TEXT NOT NULL,
            age INTEGER NOT NULL,
            heightCm INTEGER NOT NULL,
            weightKg INTEGER NOT NULL,
            targetWeightKg INTEGER NOT NULL,
            goal TEXT NOT NULL,
            activityLevel REAL NOT NULL
          )
          ''',
        );
        await db.execute(
          '''
          CREATE TABLE $_profileTable (
            id INTEGER PRIMARY KEY,
            username TEXT,
            firstName TEXT,
            lastName TEXT,
            email TEXT,
            passwordHash TEXT,
            isGuest INTEGER NOT NULL,
            createdAt TEXT
          )
          ''',
        );
        await db.execute(
          '''
          CREATE TABLE $_answersTable (
            questionId TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
          ''',
        );
        await db.execute(
          '''
          CREATE TABLE $_weightsTable (
            date TEXT PRIMARY KEY,
            weight REAL NOT NULL
          )
          ''',
        );
        await db.execute(
          '''
          CREATE TABLE $_workoutsTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            title TEXT NOT NULL,
            type TEXT NOT NULL,
            detail TEXT,
            intensity REAL NOT NULL
          )
          ''',
        );
        await db.execute(
          '''
          CREATE TABLE $_nutritionTable (
            date TEXT PRIMARY KEY,
            calories INTEGER NOT NULL,
            protein INTEGER NOT NULL,
            carbs INTEGER NOT NULL,
            fats INTEGER NOT NULL
          )
          ''',
        );
        await db.execute(
          '''
          CREATE TABLE $_mealsTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            dateTime TEXT NOT NULL,
            title TEXT NOT NULL,
            subtitle TEXT NOT NULL,
            mealType TEXT NOT NULL,
            calories INTEGER NOT NULL,
            protein INTEGER NOT NULL,
            carbs INTEGER NOT NULL,
            fats INTEGER NOT NULL,
            imageBase64 TEXT,
            grams INTEGER,
            detectedItems TEXT,
            baseCaloriesPer100g REAL,
            baseProteinPer100g REAL,
            baseCarbsPer100g REAL,
            baseFatsPer100g REAL
          )
          ''',
        );
        await db.execute(
          '''
          CREATE TABLE $_metaTable (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
          ''',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            '''
            CREATE TABLE IF NOT EXISTS $_profileTable (
              id INTEGER PRIMARY KEY,
              username TEXT,
              firstName TEXT,
              lastName TEXT,
              email TEXT,
              passwordHash TEXT,
              isGuest INTEGER NOT NULL,
              createdAt TEXT
            )
            ''',
          );
          await db.execute(
            '''
            CREATE TABLE IF NOT EXISTS $_answersTable (
              questionId TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
            ''',
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE $_mealsTable ADD COLUMN imageBase64 TEXT',
          );
          await db.execute(
            'ALTER TABLE $_mealsTable ADD COLUMN grams INTEGER',
          );
          await db.execute(
            'ALTER TABLE $_mealsTable ADD COLUMN detectedItems TEXT',
          );
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE $_mealsTable ADD COLUMN baseCaloriesPer100g REAL',
          );
          await db.execute(
            'ALTER TABLE $_mealsTable ADD COLUMN baseProteinPer100g REAL',
          );
          await db.execute(
            'ALTER TABLE $_mealsTable ADD COLUMN baseCarbsPer100g REAL',
          );
          await db.execute(
            'ALTER TABLE $_mealsTable ADD COLUMN baseFatsPer100g REAL',
          );
        }
      },
    );
    _db = db;
    return db;
  }

  Future<AppState> loadState() async {
    if (kIsWeb) {
      return _loadFromPrefs();
    }
    return _loadFromDb();
  }

  Future<AppState> _loadFromPrefs() async {
    final prefs = await _preferences();
    NutritionPlan? plan;
    final planRaw = prefs.getString(_planKey);
    if (planRaw != null) {
      final decoded = jsonDecode(planRaw) as Map<String, dynamic>;
      plan = _planFromMap(decoded);
    }

    UserProfile? profile;
    final profileRaw = prefs.getString(_profileKey);
    if (profileRaw != null) {
      final decoded = jsonDecode(profileRaw) as Map<String, dynamic>;
      profile = UserProfile.fromMap(decoded);
    }

    final answersRaw = prefs.getString(_answersKey);
    final questionnaireAnswers = _decodeStringMap(answersRaw);

    final weights = _decodeList(prefs.getString(_weightsKey))
        .map((item) => WeightEntry.fromMap(item))
        .toList();
    final workouts = _decodeList(prefs.getString(_workoutsKey))
        .map((item) => WorkoutEntry.fromMap(item))
        .toList();
    final nutritionEntries = _decodeList(prefs.getString(_nutritionKey))
        .map((item) => DailyNutritionEntry.fromMap(item))
        .toList();
    final mealEntries = _decodeList(prefs.getString(_mealsKey))
        .map((item) => MealEntry.fromMap(item))
        .toList();

    Uint8List? profileImage;
    final imageRaw = prefs.getString(_profileImageKey);
    if (imageRaw != null && imageRaw.isNotEmpty) {
      profileImage = base64Decode(imageRaw);
    }

    DateTime? lastSync;
    final syncRaw = prefs.getString(_lastSyncKey);
    if (syncRaw != null && syncRaw.isNotEmpty) {
      lastSync = DateTime.tryParse(syncRaw);
    }

    return AppState(
      plan: plan,
      profile: profile,
      questionnaireAnswers: questionnaireAnswers,
      weights: weights,
      workouts: workouts,
      nutritionEntries: nutritionEntries,
      mealEntries: mealEntries,
      profileImage: profileImage,
      lastSync: lastSync,
    );
  }

  Future<AppState> _loadFromDb() async {
    final db = await _database();

    NutritionPlan? plan;
    final planRows = await db.query(
      _planTable,
      where: 'id = ?',
      whereArgs: [_planRowId],
      limit: 1,
    );
    if (planRows.isNotEmpty) {
      plan = _planFromMap(Map<String, dynamic>.from(planRows.first));
    }

    UserProfile? profile;
    final profileRows = await db.query(
      _profileTable,
      where: 'id = ?',
      whereArgs: [_planRowId],
      limit: 1,
    );
    if (profileRows.isNotEmpty) {
      profile =
          UserProfile.fromMap(Map<String, dynamic>.from(profileRows.first));
    }

    final answersRows = await db.query(_answersTable);
    final questionnaireAnswers = <String, String>{};
    for (final row in answersRows) {
      final id = row['questionId'] as String?;
      final value = row['value'] as String?;
      if (id != null && value != null) {
        questionnaireAnswers[id] = value;
      }
    }

    final weightRows = await db.query(_weightsTable);
    final weights = weightRows
        .map((item) => WeightEntry.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    final workoutRows = await db.query(_workoutsTable);
    final workouts = workoutRows
        .map((item) => WorkoutEntry.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    final nutritionRows = await db.query(_nutritionTable);
    final nutritionEntries = nutritionRows
        .map(
          (item) => DailyNutritionEntry.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();

    final mealRows = await db.query(_mealsTable);
    final mealEntries = mealRows
        .map((item) => MealEntry.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    Uint8List? profileImage;
    DateTime? lastSync;
    final metaRows = await db.query(_metaTable);
    for (final row in metaRows) {
      final key = row['key'] as String?;
      final value = row['value'] as String?;
      if (key == null || value == null) {
        continue;
      }
      if (key == _profileImageKey && value.isNotEmpty) {
        profileImage = base64Decode(value);
      } else if (key == _lastSyncKey && value.isNotEmpty) {
        lastSync = DateTime.tryParse(value);
      }
    }

    return AppState(
      plan: plan,
      profile: profile,
      questionnaireAnswers: questionnaireAnswers,
      weights: weights,
      workouts: workouts,
      nutritionEntries: nutritionEntries,
      mealEntries: mealEntries,
      profileImage: profileImage,
      lastSync: lastSync,
    );
  }

  Future<void> saveState(AppState state) async {
    if (kIsWeb) {
      return _saveToPrefs(state);
    }
    return _saveToDb(state);
  }

  Future<void> clearState() async {
    if (kIsWeb) {
      final prefs = await _preferences();
      await prefs.remove(_planKey);
      await prefs.remove(_profileKey);
      await prefs.remove(_answersKey);
      await prefs.remove(_weightsKey);
      await prefs.remove(_workoutsKey);
      await prefs.remove(_nutritionKey);
      await prefs.remove(_mealsKey);
      await prefs.remove(_profileImageKey);
      await prefs.remove(_lastSyncKey);
      return;
    }

    final db = await _database();
    await db.transaction((txn) async {
      final batch = txn.batch();
      batch.delete(_planTable);
      batch.delete(_profileTable);
      batch.delete(_answersTable);
      batch.delete(_weightsTable);
      batch.delete(_workoutsTable);
      batch.delete(_nutritionTable);
      batch.delete(_mealsTable);
      batch.delete(_metaTable);
      await batch.commit(noResult: true);
    });
  }

  Future<void> _saveToPrefs(AppState state) async {
    final prefs = await _preferences();
    if (state.plan != null) {
      await prefs.setString(_planKey, jsonEncode(_planToMap(state.plan!)));
    }
    if (state.profile != null) {
      await prefs.setString(
        _profileKey,
        jsonEncode(state.profile!.toMap()),
      );
    } else {
      await prefs.remove(_profileKey);
    }
    await prefs.setString(
      _answersKey,
      jsonEncode(state.questionnaireAnswers),
    );
    await prefs.setString(
      _weightsKey,
      jsonEncode(state.weights.map((e) => e.toMap()).toList()),
    );
    await prefs.setString(
      _workoutsKey,
      jsonEncode(state.workouts.map((e) => e.toMap()).toList()),
    );
    await prefs.setString(
      _nutritionKey,
      jsonEncode(state.nutritionEntries.map((e) => e.toMap()).toList()),
    );
    await prefs.setString(
      _mealsKey,
      jsonEncode(state.mealEntries.map((e) => e.toMap()).toList()),
    );
    if (state.profileImage != null) {
      await prefs.setString(
        _profileImageKey,
        base64Encode(state.profileImage!),
      );
    }
    if (state.lastSync != null) {
      await prefs.setString(_lastSyncKey, state.lastSync!.toIso8601String());
    }
  }

  Future<void> _saveToDb(AppState state) async {
    final db = await _database();
    await db.transaction((txn) async {
      final batch = txn.batch();

      if (state.plan != null) {
        final map = _planToMap(state.plan!)..['id'] = _planRowId;
        batch.insert(
          _planTable,
          map,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      if (state.profile != null) {
        final map = state.profile!.toMap()..['id'] = _planRowId;
        batch.insert(
          _profileTable,
          map,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } else {
        batch.delete(_profileTable);
      }

      batch.delete(_answersTable);
      for (final entry in state.questionnaireAnswers.entries) {
        batch.insert(
          _answersTable,
          {
            'questionId': entry.key,
            'value': entry.value,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      batch.delete(_weightsTable);
      for (final entry in state.weights) {
        batch.insert(
          _weightsTable,
          entry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      batch.delete(_workoutsTable);
      for (final entry in state.workouts) {
        batch.insert(_workoutsTable, entry.toMap());
      }

      batch.delete(_nutritionTable);
      for (final entry in state.nutritionEntries) {
        batch.insert(
          _nutritionTable,
          entry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      batch.delete(_mealsTable);
      for (final entry in state.mealEntries) {
        final mealMap = entry.toMap();
        mealMap['detectedItems'] = jsonEncode(entry.detectedItems);
        batch.insert(_mealsTable, mealMap);
      }

      if (state.profileImage != null) {
        batch.insert(
          _metaTable,
          {
            'key': _profileImageKey,
            'value': base64Encode(state.profileImage!),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (state.lastSync != null) {
        batch.insert(
          _metaTable,
          {
            'key': _lastSyncKey,
            'value': state.lastSync!.toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
    });
  }

  List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Map<String, String> _decodeStringMap(String? raw) {
    if (raw == null || raw.isEmpty) {
      return {};
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((key, value) => MapEntry(key, value.toString()));
  }

  Map<String, dynamic> _planToMap(NutritionPlan plan) {
    return {
      'caloriesGoal': plan.caloriesGoal,
      'proteinGrams': plan.proteinGrams,
      'carbsGrams': plan.carbsGrams,
      'fatsGrams': plan.fatsGrams,
      'displayName': plan.displayName,
      'sex': plan.sex,
      'age': plan.age,
      'heightCm': plan.heightCm,
      'weightKg': plan.weightKg,
      'targetWeightKg': plan.targetWeightKg,
      'goal': plan.goal,
      'activityLevel': plan.activityLevel,
    };
  }

  NutritionPlan _planFromMap(Map<String, dynamic> map) {
    return NutritionPlan(
      caloriesGoal: map['caloriesGoal'] as int,
      proteinGrams: map['proteinGrams'] as int,
      carbsGrams: map['carbsGrams'] as int,
      fatsGrams: map['fatsGrams'] as int,
      displayName: map['displayName'] as String,
      sex: map['sex'] as String,
      age: map['age'] as int,
      heightCm: map['heightCm'] as int,
      weightKg: map['weightKg'] as int,
      targetWeightKg: map['targetWeightKg'] as int,
      goal: map['goal'] as String,
      activityLevel: (map['activityLevel'] as num).toDouble(),
    );
  }
}
