import 'dart:convert';
import 'dart:typed_data';

import '../models/nutrition_plan.dart';
import '../models/user_entries.dart';
import '../models/user_profile.dart';
import 'app_storage.dart';

Map<String, dynamic> appStateToJson(AppState state) {
  return {
    'plan': state.plan == null ? null : _planToMap(state.plan!),
    'profile': state.profile?.toMap(),
    'questionnaireAnswers': state.questionnaireAnswers,
    'weights': state.weights.map((e) => e.toMap()).toList(),
    'workouts': state.workouts.map((e) => e.toMap()).toList(),
    'nutritionEntries': state.nutritionEntries.map((e) => e.toMap()).toList(),
    'mealEntries': state.mealEntries.map((e) => e.toMap()).toList(),
    'profileImage': state.profileImage == null
        ? null
        : base64Encode(state.profileImage!),
    'lastSync': state.lastSync?.toIso8601String(),
  };
}

AppState appStateFromJson(Map<String, dynamic> json) {
  final planRaw = json['plan'] as Map<String, dynamic>?;
  final profileRaw = json['profile'] as Map<String, dynamic>?;
  final answersRaw = json['questionnaireAnswers'] as Map<String, dynamic>?;

  final weightsRaw = json['weights'] as List<dynamic>? ?? [];
  final workoutsRaw = json['workouts'] as List<dynamic>? ?? [];
  final nutritionRaw = json['nutritionEntries'] as List<dynamic>? ?? [];
  final mealsRaw = json['mealEntries'] as List<dynamic>? ?? [];

  final profileImageRaw = json['profileImage'] as String?;
  final lastSyncRaw = json['lastSync'] as String?;

  return AppState(
    plan: planRaw == null ? null : _planFromMap(planRaw),
    profile: profileRaw == null ? null : UserProfile.fromMap(profileRaw),
    questionnaireAnswers: answersRaw == null
        ? {}
        : answersRaw.map((key, value) => MapEntry(key, value.toString())),
    weights: weightsRaw
        .map((item) => WeightEntry.fromMap(Map<String, dynamic>.from(item)))
        .toList(),
    workouts: workoutsRaw
        .map((item) => WorkoutEntry.fromMap(Map<String, dynamic>.from(item)))
        .toList(),
    nutritionEntries: nutritionRaw
        .map(
          (item) => DailyNutritionEntry.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(),
    mealEntries: mealsRaw
        .map((item) => MealEntry.fromMap(Map<String, dynamic>.from(item)))
        .toList(),
    profileImage: profileImageRaw == null || profileImageRaw.isEmpty
        ? null
        : base64Decode(profileImageRaw),
    lastSync: lastSyncRaw == null || lastSyncRaw.isEmpty
        ? null
        : DateTime.tryParse(lastSyncRaw),
  );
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
