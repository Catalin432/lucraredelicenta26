class AnalyzedMeal {
  final String imageId;
  final String title;
  final int calories;
  final int protein;
  final int carbs;
  final int fats;
  final int? grams;
  final List<String> detectedItems;

  const AnalyzedMeal({
    required this.imageId,
    required this.title,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.grams,
    required this.detectedItems,
  });

  factory AnalyzedMeal.fromMap(Map<String, dynamic> map) {
    final detectedRaw = map['detectedItems'];
    return AnalyzedMeal(
      imageId: map['imageId'] as String? ?? '',
      title: map['title'] as String? ?? 'Detected meal',
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      protein: (map['protein'] as num?)?.toInt() ?? 0,
      carbs: (map['carbs'] as num?)?.toInt() ?? 0,
      fats: (map['fats'] as num?)?.toInt() ?? 0,
      grams: (map['grams'] as num?)?.toInt(),
      detectedItems: detectedRaw is List
          ? detectedRaw
              .whereType<Object?>()
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toList()
          : const [],
    );
  }
}
