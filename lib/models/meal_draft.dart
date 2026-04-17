class MealDraft {
  final DateTime dateTime;
  final String title;
  final String subtitle;
  final String mealType;
  final int? calories;
  final int? protein;
  final int? carbs;
  final int? fats;
  final String? imageBase64;
  final int? grams;
  final List<String> detectedItems;

  const MealDraft({
    required this.dateTime,
    required this.title,
    required this.subtitle,
    required this.mealType,
    this.calories,
    this.protein,
    this.carbs,
    this.fats,
    this.imageBase64,
    this.grams,
    this.detectedItems = const <String>[],
  });

  MealDraft copyWith({
    DateTime? dateTime,
    String? title,
    String? subtitle,
    String? mealType,
    int? calories,
    bool clearCalories = false,
    int? protein,
    bool clearProtein = false,
    int? carbs,
    bool clearCarbs = false,
    int? fats,
    bool clearFats = false,
    String? imageBase64,
    bool clearImage = false,
    int? grams,
    bool clearGrams = false,
    List<String>? detectedItems,
  }) {
    return MealDraft(
      dateTime: dateTime ?? this.dateTime,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      mealType: mealType ?? this.mealType,
      calories: clearCalories ? null : calories ?? this.calories,
      protein: clearProtein ? null : protein ?? this.protein,
      carbs: clearCarbs ? null : carbs ?? this.carbs,
      fats: clearFats ? null : fats ?? this.fats,
      imageBase64: clearImage ? null : imageBase64 ?? this.imageBase64,
      grams: clearGrams ? null : grams ?? this.grams,
      detectedItems: detectedItems ?? this.detectedItems,
    );
  }
}
