import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/nutrition_history.dart';
import '../models/meal_type.dart';
import '../models/user_entries.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';
import '../widgets/page_fade.dart';

class JournalScreen extends StatefulWidget {
  final List<MealEntry> meals;
  final List<DailyNutritionEntry> nutritionEntries;
  final int calorieGoal;

  const JournalScreen({
    super.key,
    required this.meals,
    required this.nutritionEntries,
    required this.calorieGoal,
  });

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _openCalendar() {
    final summariesByDay = _buildNutritionSummaries(
      mergedNutritionEntries(widget.nutritionEntries, widget.meals),
      widget.calorieGoal,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CalendarSheet(
        selectedDate: _selectedDate,
        summariesByDay: summariesByDay,
        onSelect: (date) => setState(() => _selectedDate = date),
      ),
    );
  }

  void _openMealDetails(MealEntry meal) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _MealDetailSheet(meal: meal),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveNutritionEntries = mergedNutritionEntries(
      widget.nutritionEntries,
      widget.meals,
    );
    final mealsForDay = widget.meals
        .where((meal) => _dateKey(meal.dateTime) == _selectedDate)
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final groupedMeals = _groupMealsForDisplay(mealsForDay);
    final totals = effectiveNutritionEntries.firstWhere(
      (entry) => _dateKey(entry.date) == _selectedDate,
      orElse: () => DailyNutritionEntry(
        date: _selectedDate,
        calories: 0,
        protein: 0,
        carbs: 0,
        fats: 0,
      ),
    );
    final summary = _DayNutritionSummary.fromEntry(
      totals.calories == 0 ? null : totals,
      widget.calorieGoal,
    );

    return SafeArea(
      child: PageFade(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Journal',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(_selectedDate),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: _openCalendar,
                    icon: const Icon(Icons.calendar_month_rounded, size: 20),
                    label: const Text('Calendar'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accentBlue,
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              MonoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Daily total',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${totals.calories} kcal',
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _StatusBadge(summary: summary),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      summary.message(widget.calorieGoal),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _MacroSummaryChip(
                            label: 'Protein',
                            value: '${totals.protein}g',
                            color: AppColors.macroProtein,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MacroSummaryChip(
                            label: 'Carbs',
                            value: '${totals.carbs}g',
                            color: AppColors.macroCarbs,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MacroSummaryChip(
                            label: 'Fats',
                            value: '${totals.fats}g',
                            color: AppColors.macroFats,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (mealsForDay.isEmpty)
                MonoCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'No meals for this day',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Pick another day from the calendar or add a meal from Home.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var sectionIndex = 0;
                        sectionIndex < groupedMeals.length;
                        sectionIndex++) ...[
                      _MealSectionHeader(
                        title: groupedMeals[sectionIndex].title,
                      ),
                      const SizedBox(height: 10),
                      for (var mealIndex = 0;
                          mealIndex < groupedMeals[sectionIndex].meals.length;
                          mealIndex++) ...[
                        _MealListCard(
                          meal: groupedMeals[sectionIndex].meals[mealIndex],
                          color: _mealColor(
                            groupedMeals[sectionIndex]
                                .meals[mealIndex]
                                .mealType,
                          ),
                          onTap: () => _openMealDetails(
                            groupedMeals[sectionIndex].meals[mealIndex],
                          ),
                        ),
                        if (mealIndex !=
                            groupedMeals[sectionIndex].meals.length - 1)
                          const SizedBox(height: 10),
                      ],
                      if (sectionIndex != groupedMeals.length - 1)
                        const SizedBox(height: 14),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MealSectionData {
  final String title;
  final List<MealEntry> meals;

  const _MealSectionData({
    required this.title,
    required this.meals,
  });
}

List<_MealSectionData> _groupMealsForDisplay(List<MealEntry> meals) {
  final grouped = <String, List<MealEntry>>{};

  for (final meal in meals) {
    final title = normalizeMealType(meal.mealType);
    grouped.putIfAbsent(title, () => <MealEntry>[]).add(meal);
  }

  return grouped.entries
      .map(
        (entry) => _MealSectionData(
          title: entry.key,
          meals: entry.value..sort((a, b) => a.dateTime.compareTo(b.dateTime)),
        ),
      )
      .toList();
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final now = DateTime.now();
  final isToday =
      now.year == date.year && now.month == date.month && now.day == date.day;
  final prefix = isToday ? 'Today' : 'Date';
  return '$prefix, ${date.day} ${months[date.month - 1]}';
}

String _formatTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

DateTime _dateKey(DateTime date) => DateTime(date.year, date.month, date.day);

Color _mealColor(String type) {
  switch (normalizeMealType(type)) {
    case 'Breakfast':
      return AppColors.macroProtein;
    case 'Lunch':
      return AppColors.macroCarbs;
    case 'Dinner':
      return AppColors.macroFats;
    case 'Snack':
      return AppColors.secondary;
    default:
      return AppColors.secondary;
  }
}

Map<DateTime, _DayNutritionSummary> _buildNutritionSummaries(
  List<DailyNutritionEntry> entries,
  int calorieGoal,
) {
  final summaries = <DateTime, _DayNutritionSummary>{};
  for (final entry in entries) {
    summaries[_dateKey(entry.date)] =
        _DayNutritionSummary.fromEntry(entry, calorieGoal);
  }
  return summaries;
}

enum _DayStatus { noData, onTrack, aboveTarget }

class _DayNutritionSummary {
  final int calories;
  final _DayStatus status;

  const _DayNutritionSummary({
    required this.calories,
    required this.status,
  });

  factory _DayNutritionSummary.fromEntry(
    DailyNutritionEntry? entry,
    int calorieGoal,
  ) {
    if (entry == null || entry.calories == 0) {
      return const _DayNutritionSummary(
        calories: 0,
        status: _DayStatus.noData,
      );
    }

    if (entry.calories > calorieGoal) {
      return _DayNutritionSummary(
        calories: entry.calories,
        status: _DayStatus.aboveTarget,
      );
    }

    return _DayNutritionSummary(
      calories: entry.calories,
      status: _DayStatus.onTrack,
    );
  }

  Color get accentColor {
    switch (status) {
      case _DayStatus.onTrack:
        return AppColors.accentMint;
      case _DayStatus.aboveTarget:
        return AppColors.accentRose;
      case _DayStatus.noData:
        return AppColors.mutedSoft;
    }
  }

  Color get backgroundColor {
    switch (status) {
      case _DayStatus.onTrack:
        return AppColors.accentMintSoft;
      case _DayStatus.aboveTarget:
        return AppColors.accentRoseSoft;
      case _DayStatus.noData:
        return AppColors.surfaceSecondary;
    }
  }

  Color get borderColor {
    switch (status) {
      case _DayStatus.onTrack:
        return AppColors.accentMint.withOpacity(0.2);
      case _DayStatus.aboveTarget:
        return AppColors.accentRose.withOpacity(0.2);
      case _DayStatus.noData:
        return AppColors.divider;
    }
  }

  String get label {
    switch (status) {
      case _DayStatus.onTrack:
        return 'On target';
      case _DayStatus.aboveTarget:
        return 'Above target';
      case _DayStatus.noData:
        return 'No data';
    }
  }

  String message(int calorieGoal) {
    switch (status) {
      case _DayStatus.onTrack:
        return '${calorieGoal - calories} kcal under your ${calorieGoal} kcal goal.';
      case _DayStatus.aboveTarget:
        return '${calories - calorieGoal} kcal above your ${calorieGoal} kcal goal.';
      case _DayStatus.noData:
        return 'No meals were logged for this day yet.';
    }
  }
}

class _StatusBadge extends StatelessWidget {
  final _DayNutritionSummary summary;

  const _StatusBadge({
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: summary.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: summary.borderColor),
      ),
      child: Text(
        summary.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: summary.accentColor,
        ),
      ),
    );
  }
}

class _MacroSummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroSummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MealSectionHeader extends StatelessWidget {
  final String title;

  const _MealSectionHeader({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
      ),
    );
  }
}

class _MealListCard extends StatelessWidget {
  final MealEntry meal;
  final Color color;
  final VoidCallback onTap;

  const _MealListCard({
    required this.meal,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final title = _displayMealTitle(meal);
    final subtitle = _displayMealSubtitle(meal);

    return GestureDetector(
      onTap: onTap,
      child: MonoCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 52,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.restaurant_rounded,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${meal.calories} kcal',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatTime(meal.dateTime),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MealDetailSheet extends StatelessWidget {
  final MealEntry meal;

  const _MealDetailSheet({
    required this.meal,
  });

  @override
  Widget build(BuildContext context) {
    final title = _displayMealTitle(meal);
    final subtitle = _displayMealSubtitle(meal);
    final imageBytes = _mealImageBytes(meal);
    final ingredients = _mealIngredients(meal);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (imageBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.memory(
                  imageBytes,
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 18),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$subtitle - ${normalizeMealType(meal.mealType)} - ${_formatTime(meal.dateTime)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.accentAmber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Calories',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${meal.calories} kcal',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _DetailStat(
                    label: 'Portion size',
                    value: meal.grams == null ? '--' : '${meal.grams} g',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DetailStat(
                    label: 'Per 100g',
                    value: '${meal.resolvedCaloriesPer100g.round()} kcal',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _DetailStat(
                    label: 'Protein',
                    value: '${meal.protein} g',
                    color: AppColors.macroProtein,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DetailStat(
                    label: 'Carbs',
                    value: '${meal.carbs} g',
                    color: AppColors.macroCarbs,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DetailStat(
                    label: 'Fats',
                    value: '${meal.fats} g',
                    color: AppColors.macroFats,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            MonoCard(
              color: AppColors.surfaceSecondary,
              boxShadow: const <BoxShadow>[],
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InlineFactChip(
                    label: 'Protein / 100g',
                    value:
                        '${meal.resolvedProteinPer100g.toStringAsFixed(1)} g',
                  ),
                  _InlineFactChip(
                    label: 'Carbs / 100g',
                    value: '${meal.resolvedCarbsPer100g.toStringAsFixed(1)} g',
                  ),
                  _InlineFactChip(
                    label: 'Fats / 100g',
                    value: '${meal.resolvedFatsPer100g.toStringAsFixed(1)} g',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Ingredients',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ingredients
                  .map(
                    (item) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

Uint8List? _mealImageBytes(MealEntry meal) {
  final rawImage = meal.imageBase64?.trim();
  final image = rawImage != null && rawImage.startsWith('data:')
      ? rawImage.split(',').last.trim()
      : rawImage;
  if (image == null || image.isEmpty) {
    return null;
  }

  try {
    return base64Decode(image);
  } catch (_) {
    return null;
  }
}

String _displayMealTitle(MealEntry meal) {
  final title = meal.title.trim();
  if (!_looksLikeMealNoise(title)) {
    return title;
  }

  final fallbackItems = meal.detectedItems
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty && !_looksLikeMealNoise(item))
      .toList();
  if (fallbackItems.isNotEmpty) {
    return fallbackItems.take(3).join(', ');
  }

  return 'Detected meal';
}

String _displayMealSubtitle(MealEntry meal) {
  final normalized = meal.subtitle.trim().toLowerCase();
  if (normalized.isEmpty) {
    return 'Photo analysis';
  }
  if (normalized.contains('logmeal') ||
      normalized.contains('detected from gallery') ||
      normalized.contains('detected by camera')) {
    return 'Photo analysis';
  }
  return meal.subtitle.trim();
}

List<String> _mealIngredients(MealEntry meal) {
  final detected = meal.detectedItems
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty && !_looksLikeMealNoise(item))
      .toList();
  if (detected.isNotEmpty) {
    return detected;
  }

  final title = _displayMealTitle(meal);
  final normalized = title
      .replaceAll('/', ',')
      .replaceAll(' with ', ',')
      .replaceAll(' and ', ',')
      .replaceAll(' & ', ',');
  final inferred = normalized
      .split(',')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();
  if (inferred.isNotEmpty) {
    return inferred;
  }

  return [title];
}

bool _looksLikeMealNoise(String value) {
  final normalized = value.trim().toLowerCase();
  if (normalized.isEmpty) {
    return true;
  }

  const banned = [
    'protein',
    'proteins',
    'carbs',
    'carbohydrates',
    'fat',
    'fats',
    'lipid',
    'energy',
    'calorie',
    'calories',
    'kcal',
    'saturated fats',
    'fiber',
    'sugar',
    'salt',
    'nutrition',
  ];

  return banned.any(
    (token) =>
        normalized == token ||
        normalized.startsWith('$token,') ||
        normalized.endsWith(', $token') ||
        normalized.contains(', $token,') ||
        normalized.contains(token),
  );
}

class _DetailStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _DetailStat({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      color: AppColors.surfaceSecondary,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color ?? AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineFactChip extends StatelessWidget {
  final String label;
  final String value;

  const _InlineFactChip({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarSheet extends StatefulWidget {
  final DateTime selectedDate;
  final Map<DateTime, _DayNutritionSummary> summariesByDay;
  final ValueChanged<DateTime> onSelect;

  const _CalendarSheet({
    required this.selectedDate,
    required this.summariesByDay,
    required this.onSelect,
  });

  @override
  State<_CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<_CalendarSheet> {
  int _monthOffset = 0;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month + _monthOffset, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekday = _weekdayIndex(month);
    final monthLabel = _monthLabel(month);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => setState(() => _monthOffset -= 1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  monthLabel,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _monthOffset += 1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose a day to review your meals.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                _WeekDayLabel('M'),
                _WeekDayLabel('T'),
                _WeekDayLabel('W'),
                _WeekDayLabel('T'),
                _WeekDayLabel('F'),
                _WeekDayLabel('S'),
                _WeekDayLabel('S'),
              ],
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 10,
                crossAxisSpacing: 8,
                childAspectRatio: 0.86,
              ),
              itemCount: 42,
              itemBuilder: (context, index) {
                final dayIndex = index - firstWeekday + 1;
                if (dayIndex < 1 || dayIndex > daysInMonth) {
                  return const SizedBox.shrink();
                }

                final date = DateTime(month.year, month.month, dayIndex);
                final key = _dateKey(date);
                final isFuture =
                    date.isAfter(DateTime(now.year, now.month, now.day));
                final isSelected = key == _dateKey(widget.selectedDate);
                final summary = widget.summariesByDay[key] ??
                    const _DayNutritionSummary(
                      calories: 0,
                      status: _DayStatus.noData,
                    );

                return InkWell(
                  onTap: isFuture
                      ? null
                      : () {
                          widget.onSelect(key);
                          Navigator.of(context).pop();
                        },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _calendarCellColor(
                        summary: summary,
                        isSelected: isSelected,
                        isFuture: isFuture,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _calendarCellBorder(
                          summary: summary,
                          isSelected: isSelected,
                          isFuture: isFuture,
                        ),
                        width: isSelected ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayIndex',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? Colors.white
                                : isFuture
                                    ? AppColors.mutedSoft
                                    : AppColors.primary,
                          ),
                        ),
                        if (summary.calories > 0) ...[
                          const SizedBox(height: 8),
                          Text(
                            '${summary.calories}',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color:
                                  isSelected ? Colors.white : AppColors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  int _weekdayIndex(DateTime date) {
    final weekday = date.weekday;
    return weekday == DateTime.sunday ? 6 : weekday - 1;
  }

  String _monthLabel(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Color _calendarCellColor({
    required _DayNutritionSummary summary,
    required bool isSelected,
    required bool isFuture,
  }) {
    if (isFuture) {
      return AppColors.surfaceSecondary.withOpacity(0.5);
    }
    if (isSelected) {
      return AppColors.accentBlue;
    }
    return summary.backgroundColor;
  }

  Color _calendarCellBorder({
    required _DayNutritionSummary summary,
    required bool isSelected,
    required bool isFuture,
  }) {
    if (isFuture) {
      return AppColors.divider.withOpacity(0.7);
    }
    if (isSelected) {
      return AppColors.accentBlue;
    }
    return summary.borderColor;
  }
}

class _WeekDayLabel extends StatelessWidget {
  final String label;

  const _WeekDayLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: AppColors.muted,
      ),
    );
  }
}
