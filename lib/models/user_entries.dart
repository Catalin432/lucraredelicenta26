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
  });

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
    );
  }
}
