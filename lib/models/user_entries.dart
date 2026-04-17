import 'dart:convert';

class MacroGoals {
  final int calories;
  final int protein;
  final int carbs;
  final int fats;

  const MacroGoals({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
  });
}

class WeightEntry {
  final DateTime date;
  final double weight;

  const WeightEntry({
    required this.date,
    required this.weight,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date.toIso8601String(),
      'weight': weight,
    };
  }

  factory WeightEntry.fromMap(Map<String, dynamic> map) {
    return WeightEntry(
      date: DateTime.parse(map['date'] as String),
      weight: (map['weight'] as num).toDouble(),
    );
  }
}

class WorkoutEntry {
  final DateTime date;
  final String title;
  final String type;
  final String? detail;
  final double intensity;

  const WorkoutEntry({
    required this.date,
    required this.title,
    required this.type,
    required this.intensity,
    this.detail,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date.toIso8601String(),
      'title': title,
      'type': type,
      'detail': detail,
      'intensity': intensity,
    };
  }

  factory WorkoutEntry.fromMap(Map<String, dynamic> map) {
    return WorkoutEntry(
      date: DateTime.parse(map['date'] as String),
      title: map['title'] as String,
      type: map['type'] as String,
      detail: map['detail'] as String?,
      intensity: (map['intensity'] as num).toDouble(),
    );
  }
}

class DailyNutritionEntry {
  final DateTime date;
  final int calories;
  final int protein;
  final int carbs;
  final int fats;

  const DailyNutritionEntry({
    required this.date,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
  });

  DailyNutritionEntry copyWith({
    int? calories,
    int? protein,
    int? carbs,
    int? fats,
  }) {
    return DailyNutritionEntry(
      date: date,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fats: fats ?? this.fats,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date.toIso8601String(),
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fats': fats,
    };
  }

  factory DailyNutritionEntry.fromMap(Map<String, dynamic> map) {
    return DailyNutritionEntry(
      date: DateTime.parse(map['date'] as String),
      calories: (map['calories'] as num).toInt(),
      protein: (map['protein'] as num).toInt(),
      carbs: (map['carbs'] as num).toInt(),
      fats: (map['fats'] as num).toInt(),
    );
  }
}

class NutritionDelta {
  final int calories;
  final int protein;
  final int carbs;
  final int fats;

  const NutritionDelta({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
  });
}

class MealEntry {
  final DateTime dateTime;
  final String title;
  final String subtitle;
  final String mealType;
  final int calories;
  final int protein;
  final int carbs;
  final int fats;
  final String? imageBase64;
  final int? grams;
  final List<String> detectedItems;
  final double? baseCaloriesPer100g;
  final double? baseProteinPer100g;
  final double? baseCarbsPer100g;
  final double? baseFatsPer100g;

  const MealEntry({
    required this.dateTime,
    required this.title,
    required this.subtitle,
    required this.mealType,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    this.imageBase64,
    this.grams,
    this.detectedItems = const [],
    this.baseCaloriesPer100g,
    this.baseProteinPer100g,
    this.baseCarbsPer100g,
    this.baseFatsPer100g,
  });

  MealEntry copyWith({
    DateTime? dateTime,
    String? title,
    String? subtitle,
    String? mealType,
    int? calories,
    int? protein,
    int? carbs,
    int? fats,
    String? imageBase64,
    int? grams,
    List<String>? detectedItems,
    double? baseCaloriesPer100g,
    double? baseProteinPer100g,
    double? baseCarbsPer100g,
    double? baseFatsPer100g,
  }) {
    return MealEntry(
      dateTime: dateTime ?? this.dateTime,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      mealType: mealType ?? this.mealType,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fats: fats ?? this.fats,
      imageBase64: imageBase64 ?? this.imageBase64,
      grams: grams ?? this.grams,
      detectedItems: detectedItems ?? this.detectedItems,
      baseCaloriesPer100g: baseCaloriesPer100g ?? this.baseCaloriesPer100g,
      baseProteinPer100g: baseProteinPer100g ?? this.baseProteinPer100g,
      baseCarbsPer100g: baseCarbsPer100g ?? this.baseCarbsPer100g,
      baseFatsPer100g: baseFatsPer100g ?? this.baseFatsPer100g,
    );
  }

  double get resolvedCaloriesPer100g =>
      baseCaloriesPer100g ?? _derivePer100(calories, grams);

  double get resolvedProteinPer100g =>
      baseProteinPer100g ?? _derivePer100(protein, grams);

  double get resolvedCarbsPer100g =>
      baseCarbsPer100g ?? _derivePer100(carbs, grams);

  double get resolvedFatsPer100g =>
      baseFatsPer100g ?? _derivePer100(fats, grams);

  MealEntry scaledToGrams(int updatedGrams) {
    final safeGrams = updatedGrams <= 0 ? 1 : updatedGrams;
    return copyWith(
      grams: safeGrams,
      calories: _scaleFromPer100(resolvedCaloriesPer100g, safeGrams),
      protein: _scaleFromPer100(resolvedProteinPer100g, safeGrams),
      carbs: _scaleFromPer100(resolvedCarbsPer100g, safeGrams),
      fats: _scaleFromPer100(resolvedFatsPer100g, safeGrams),
      baseCaloriesPer100g: resolvedCaloriesPer100g,
      baseProteinPer100g: resolvedProteinPer100g,
      baseCarbsPer100g: resolvedCarbsPer100g,
      baseFatsPer100g: resolvedFatsPer100g,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dateTime': dateTime.toIso8601String(),
      'title': title,
      'subtitle': subtitle,
      'mealType': mealType,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fats': fats,
      'imageBase64': imageBase64,
      'grams': grams,
      'detectedItems': detectedItems,
      'baseCaloriesPer100g': baseCaloriesPer100g,
      'baseProteinPer100g': baseProteinPer100g,
      'baseCarbsPer100g': baseCarbsPer100g,
      'baseFatsPer100g': baseFatsPer100g,
    };
  }

  factory MealEntry.fromMap(Map<String, dynamic> map) {
    final detectedItemsRaw = map['detectedItems'];
    List<String> detectedItems;
    if (detectedItemsRaw is List) {
      detectedItems = detectedItemsRaw
          .whereType<Object?>()
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    } else if (detectedItemsRaw is String &&
        detectedItemsRaw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(detectedItemsRaw);
        detectedItems = decoded is List
            ? decoded
                .whereType<Object?>()
                .map((item) => item.toString().trim())
                .where((item) => item.isNotEmpty)
                .toList()
            : const [];
      } catch (_) {
        detectedItems = const [];
      }
    } else {
      detectedItems = const [];
    }

    return MealEntry(
      dateTime: DateTime.parse(map['dateTime'] as String),
      title: map['title'] as String,
      subtitle: map['subtitle'] as String,
      mealType: map['mealType'] as String,
      calories: (map['calories'] as num).toInt(),
      protein: (map['protein'] as num).toInt(),
      carbs: (map['carbs'] as num).toInt(),
      fats: (map['fats'] as num).toInt(),
      imageBase64: map['imageBase64'] as String?,
      grams: (map['grams'] as num?)?.toInt(),
      detectedItems: detectedItems,
      baseCaloriesPer100g: (map['baseCaloriesPer100g'] as num?)?.toDouble(),
      baseProteinPer100g: (map['baseProteinPer100g'] as num?)?.toDouble(),
      baseCarbsPer100g: (map['baseCarbsPer100g'] as num?)?.toDouble(),
      baseFatsPer100g: (map['baseFatsPer100g'] as num?)?.toDouble(),
    );
  }
}

double _derivePer100(int total, int? grams) {
  final safeGrams = grams != null && grams > 0 ? grams.toDouble() : 100.0;
  return (total / safeGrams) * 100.0;
}

int _scaleFromPer100(double per100, int grams) {
  return ((per100 * grams) / 100.0).round();
}
