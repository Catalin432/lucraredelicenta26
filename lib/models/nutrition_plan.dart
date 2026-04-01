class NutritionPlan {
  final int caloriesGoal;
  final int proteinGrams;
  final int carbsGrams;
  final int fatsGrams;
  final String displayName;
  final String sex;
  final int age;
  final int heightCm;
  final int weightKg;
  final int targetWeightKg;
  final String goal;
  final double activityLevel;

  const NutritionPlan({
    required this.caloriesGoal,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    required this.displayName,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.targetWeightKg,
    required this.goal,
    required this.activityLevel,
  });

  NutritionPlan copyWith({
    int? caloriesGoal,
    int? proteinGrams,
    int? carbsGrams,
    int? fatsGrams,
    String? displayName,
    String? sex,
    int? age,
    int? heightCm,
    int? weightKg,
    int? targetWeightKg,
    String? goal,
    double? activityLevel,
  }) {
    return NutritionPlan(
      caloriesGoal: caloriesGoal ?? this.caloriesGoal,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatsGrams: fatsGrams ?? this.fatsGrams,
      displayName: displayName ?? this.displayName,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      goal: goal ?? this.goal,
      activityLevel: activityLevel ?? this.activityLevel,
    );
  }
}
