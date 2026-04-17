import '../models/nutrition_plan.dart';
import '../models/user_entries.dart';
import '../storage/app_storage.dart';

AppState seedDemoDataIfNeeded(AppState state) {
  final plan = state.plan;
  if (plan == null) {
    return state;
  }

  final shouldSeedHistory =
      state.mealEntries.isEmpty && state.nutritionEntries.isEmpty;
  final shouldSeedWeights = state.weights.length <= 1;
  if (!shouldSeedHistory && !shouldSeedWeights) {
    return state;
  }

  final seeded = _buildDemoHistory(plan);
  return AppState(
    plan: state.plan,
    profile: state.profile,
    questionnaireAnswers: state.questionnaireAnswers,
    weights: shouldSeedWeights ? seeded.weights : state.weights,
    workouts: state.workouts,
    nutritionEntries:
        shouldSeedHistory ? seeded.nutritionEntries : state.nutritionEntries,
    mealEntries: shouldSeedHistory ? seeded.mealEntries : state.mealEntries,
    profileImage: state.profileImage,
    lastSync: state.lastSync,
  );
}

AppState _buildDemoHistory(NutritionPlan plan) {
  final today = DateTime.now();
  final baseDays = List<DateTime>.generate(7, (index) {
    final date = today.subtract(Duration(days: 6 - index));
    return DateTime(date.year, date.month, date.day);
  });

  final templates = <_DemoDayTemplate>[
    _DemoDayTemplate(
      weightOffset: 0.6,
      meals: <_DemoMealTemplate>[
        _DemoMealTemplate(
          mealType: 'Breakfast',
          hour: 8,
          minute: 10,
          title: 'Omelette with Toast',
          calories: 380,
          protein: 27,
          carbs: 28,
          fats: 18,
        ),
        _DemoMealTemplate(
          mealType: 'Lunch',
          hour: 12,
          minute: 45,
          title: 'Chicken Salad Wrap',
          calories: 460,
          protein: 36,
          carbs: 41,
          fats: 17,
        ),
        _DemoMealTemplate(
          mealType: 'Dinner',
          hour: 19,
          minute: 5,
          title: 'Grilled Salmon with Rice',
          calories: 610,
          protein: 42,
          carbs: 56,
          fats: 24,
        ),
        _DemoMealTemplate(
          mealType: 'Snack',
          hour: 16,
          minute: 20,
          title: 'Greek Yogurt with Berries',
          calories: 230,
          protein: 20,
          carbs: 33,
          fats: 4,
        ),
      ],
    ),
    _DemoDayTemplate(
      weightOffset: 0.4,
      meals: <_DemoMealTemplate>[
        _DemoMealTemplate(
          mealType: 'Breakfast',
          hour: 7,
          minute: 55,
          title: 'Cottage Cheese Bowl',
          calories: 340,
          protein: 28,
          carbs: 26,
          fats: 11,
        ),
        _DemoMealTemplate(
          mealType: 'Lunch',
          hour: 13,
          minute: 5,
          title: 'Turkey Sandwich',
          calories: 430,
          protein: 32,
          carbs: 39,
          fats: 15,
        ),
        _DemoMealTemplate(
          mealType: 'Dinner',
          hour: 19,
          minute: 20,
          title: 'Beef Stir Fry with Rice',
          calories: 690,
          protein: 45,
          carbs: 67,
          fats: 24,
        ),
        _DemoMealTemplate(
          mealType: 'Snack',
          hour: 16,
          minute: 40,
          title: 'Protein Shake',
          calories: 335,
          protein: 30,
          carbs: 25,
          fats: 9,
        ),
      ],
    ),
    _DemoDayTemplate(
      weightOffset: 0.3,
      meals: <_DemoMealTemplate>[
        _DemoMealTemplate(
          mealType: 'Breakfast',
          hour: 8,
          minute: 25,
          title: 'Overnight Oats with Banana',
          calories: 410,
          protein: 19,
          carbs: 54,
          fats: 13,
        ),
        _DemoMealTemplate(
          mealType: 'Lunch',
          hour: 12,
          minute: 30,
          title: 'Caesar Salad with Chicken',
          calories: 520,
          protein: 38,
          carbs: 24,
          fats: 28,
        ),
        _DemoMealTemplate(
          mealType: 'Dinner',
          hour: 19,
          minute: 40,
          title: 'Spaghetti alla Carbonara',
          calories: 760,
          protein: 33,
          carbs: 75,
          fats: 34,
        ),
        _DemoMealTemplate(
          mealType: 'Snack',
          hour: 15,
          minute: 50,
          title: 'Rice Cakes with Peanut Butter',
          calories: 245,
          protein: 9,
          carbs: 24,
          fats: 11,
        ),
      ],
    ),
    _DemoDayTemplate(
      weightOffset: 0.2,
      meals: <_DemoMealTemplate>[
        _DemoMealTemplate(
          mealType: 'Breakfast',
          hour: 8,
          minute: 0,
          title: 'Greek Yogurt with Berries',
          calories: 250,
          protein: 20,
          carbs: 29,
          fats: 5,
        ),
        _DemoMealTemplate(
          mealType: 'Lunch',
          hour: 12,
          minute: 55,
          title: 'Tuna Poke Bowl',
          calories: 560,
          protein: 40,
          carbs: 61,
          fats: 18,
        ),
        _DemoMealTemplate(
          mealType: 'Dinner',
          hour: 19,
          minute: 15,
          title: 'Turkey Chili with Rice',
          calories: 720,
          protein: 49,
          carbs: 73,
          fats: 20,
        ),
        _DemoMealTemplate(
          mealType: 'Snack',
          hour: 16,
          minute: 10,
          title: 'Apple and Almonds',
          calories: 295,
          protein: 7,
          carbs: 27,
          fats: 17,
        ),
      ],
    ),
    _DemoDayTemplate(
      weightOffset: 0.1,
      meals: <_DemoMealTemplate>[
        _DemoMealTemplate(
          mealType: 'Breakfast',
          hour: 8,
          minute: 5,
          title: 'Protein Pancakes',
          calories: 390,
          protein: 29,
          carbs: 39,
          fats: 12,
        ),
        _DemoMealTemplate(
          mealType: 'Lunch',
          hour: 12,
          minute: 35,
          title: 'Caesar Salad with Chicken',
          calories: 510,
          protein: 37,
          carbs: 22,
          fats: 29,
        ),
        _DemoMealTemplate(
          mealType: 'Dinner',
          hour: 19,
          minute: 10,
          title: 'Chicken Teriyaki Bowl',
          calories: 595,
          protein: 44,
          carbs: 62,
          fats: 14,
        ),
        _DemoMealTemplate(
          mealType: 'Snack',
          hour: 15,
          minute: 30,
          title: 'Cottage Cheese Bowl',
          calories: 220,
          protein: 18,
          carbs: 12,
          fats: 8,
        ),
      ],
    ),
    _DemoDayTemplate(
      weightOffset: 0.0,
      meals: <_DemoMealTemplate>[
        _DemoMealTemplate(
          mealType: 'Breakfast',
          hour: 8,
          minute: 30,
          title: 'Avocado Egg Toast',
          calories: 430,
          protein: 22,
          carbs: 31,
          fats: 23,
        ),
        _DemoMealTemplate(
          mealType: 'Lunch',
          hour: 13,
          minute: 15,
          title: 'Chicken Burrito Bowl',
          calories: 610,
          protein: 42,
          carbs: 59,
          fats: 18,
        ),
        _DemoMealTemplate(
          mealType: 'Dinner',
          hour: 19,
          minute: 35,
          title: 'Sushi Set',
          calories: 740,
          protein: 38,
          carbs: 96,
          fats: 22,
        ),
        _DemoMealTemplate(
          mealType: 'Snack',
          hour: 16,
          minute: 5,
          title: 'Dark Chocolate Protein Bar',
          calories: 295,
          protein: 20,
          carbs: 23,
          fats: 11,
        ),
      ],
    ),
    _DemoDayTemplate(
      weightOffset: -0.2,
      meals: <_DemoMealTemplate>[
        _DemoMealTemplate(
          mealType: 'Breakfast',
          hour: 8,
          minute: 15,
          title: 'Scrambled Eggs and Toast',
          calories: 360,
          protein: 24,
          carbs: 27,
          fats: 16,
        ),
        _DemoMealTemplate(
          mealType: 'Lunch',
          hour: 12,
          minute: 50,
          title: 'Chicken Salad Wrap',
          calories: 475,
          protein: 35,
          carbs: 44,
          fats: 18,
        ),
        _DemoMealTemplate(
          mealType: 'Dinner',
          hour: 19,
          minute: 0,
          title: 'Grilled Salmon with Rice',
          calories: 635,
          protein: 44,
          carbs: 57,
          fats: 25,
        ),
        _DemoMealTemplate(
          mealType: 'Snack',
          hour: 16,
          minute: 45,
          title: 'Protein Shake',
          calories: 338,
          protein: 29,
          carbs: 24,
          fats: 10,
        ),
      ],
    ),
  ];

  final weights = <WeightEntry>[];
  final nutritionEntries = <DailyNutritionEntry>[];
  final mealEntries = <MealEntry>[];

  for (var i = 0; i < baseDays.length; i++) {
    final date = baseDays[i];
    final template = templates[i];
    final dailyMeals = template.meals
        .map(
          (meal) => MealEntry(
            dateTime: DateTime(
              date.year,
              date.month,
              date.day,
              meal.hour,
              meal.minute,
            ),
            title: meal.title,
            subtitle: 'Demo meal history',
            mealType: meal.mealType,
            calories: meal.calories,
            protein: meal.protein,
            carbs: meal.carbs,
            fats: meal.fats,
            grams: meal.grams,
            detectedItems: const <String>[],
          ),
        )
        .toList();

    final calories = dailyMeals.fold<int>(
      0,
      (sum, meal) => sum + meal.calories,
    );
    final protein = dailyMeals.fold<int>(0, (sum, meal) => sum + meal.protein);
    final carbs = dailyMeals.fold<int>(0, (sum, meal) => sum + meal.carbs);
    final fats = dailyMeals.fold<int>(0, (sum, meal) => sum + meal.fats);

    mealEntries.addAll(dailyMeals);
    nutritionEntries.add(
      DailyNutritionEntry(
        date: date,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fats: fats,
      ),
    );
    weights.add(
      WeightEntry(
        date: date,
        weight: (plan.weightKg + template.weightOffset),
      ),
    );
  }

  return AppState(
    plan: plan,
    profile: null,
    questionnaireAnswers: const <String, String>{},
    weights: weights,
    workouts: const <WorkoutEntry>[],
    nutritionEntries: nutritionEntries,
    mealEntries: mealEntries,
    profileImage: null,
    lastSync: null,
  );
}

class _DemoDayTemplate {
  final double weightOffset;
  final List<_DemoMealTemplate> meals;

  const _DemoDayTemplate({
    required this.weightOffset,
    required this.meals,
  });
}

class _DemoMealTemplate {
  final String mealType;
  final int hour;
  final int minute;
  final String title;
  final int calories;
  final int protein;
  final int carbs;
  final int fats;
  final int? grams;

  const _DemoMealTemplate({
    required this.mealType,
    required this.hour,
    required this.minute,
    required this.title,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    this.grams,
  });
}
