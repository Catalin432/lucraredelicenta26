import '../models/user_entries.dart';

List<DailyNutritionEntry> mergedNutritionEntries(
  List<DailyNutritionEntry> entries,
  List<MealEntry> meals,
) {
  final byDate = <DateTime, DailyNutritionEntry>{};

  for (final entry in entries) {
    final key = _dateKey(entry.date);
    byDate[key] = DailyNutritionEntry(
      date: key,
      calories: entry.calories,
      protein: entry.protein,
      carbs: entry.carbs,
      fats: entry.fats,
    );
  }

  final mealsByDate = <DateTime, List<MealEntry>>{};
  for (final meal in meals) {
    final key = _dateKey(meal.dateTime);
    mealsByDate.putIfAbsent(key, () => <MealEntry>[]).add(meal);
  }

  mealsByDate.forEach((key, value) {
    byDate[key] = DailyNutritionEntry(
      date: key,
      calories: value.fold<int>(0, (sum, meal) => sum + meal.calories),
      protein: value.fold<int>(0, (sum, meal) => sum + meal.protein),
      carbs: value.fold<int>(0, (sum, meal) => sum + meal.carbs),
      fats: value.fold<int>(0, (sum, meal) => sum + meal.fats),
    );
  });

  final merged = byDate.values.toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  return merged;
}

DateTime _dateKey(DateTime date) => DateTime(date.year, date.month, date.day);
