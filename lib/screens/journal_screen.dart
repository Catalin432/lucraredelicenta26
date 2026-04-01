import 'dart:convert';

import 'package:flutter/material.dart';
import '../models/user_entries.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';
import '../widgets/page_fade.dart';

class JournalScreen extends StatefulWidget {
  final List<MealEntry> meals;
  final List<DailyNutritionEntry> nutritionEntries;

  const JournalScreen({
    super.key,
    required this.meals,
    required this.nutritionEntries,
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
    final markedDates =
        widget.meals.map((meal) => _dateKey(meal.dateTime)).toSet();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CalendarSheet(
        selectedDate: _selectedDate,
        markedDates: markedDates,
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
    final dateLabel = _formatDate(_selectedDate);
    final mealsForDay = widget.meals
        .where((meal) => _dateKey(meal.dateTime) == _selectedDate)
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    final totals = widget.nutritionEntries.firstWhere(
      (entry) => _dateKey(entry.date) == _selectedDate,
      orElse: () => DailyNutritionEntry(
        date: _selectedDate,
        calories: 0,
        protein: 0,
        carbs: 0,
        fats: 0,
      ),
    );

    final grouped = _groupMeals(mealsForDay);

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
                        'Meal journal',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateLabel,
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
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              MonoCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Daily total',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${totals.calories} kcal',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Protein ${totals.protein}g',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.macroProtein,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Carbs ${totals.carbs}g',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.macroCarbs,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Fats ${totals.fats}g',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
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
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'No meals logged',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Add meals from the Home page to see them here.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final type in grouped.keys) ...[
                      _SectionTitle(type),
                      const SizedBox(height: 10),
                      for (final meal in grouped[type]!) ...[
                        _MealTile(
                          meal: meal,
                          color: _mealColor(type),
                          onTap: () => _openMealDetails(meal),
                        ),
                        const SizedBox(height: 12),
                      ],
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

Map<String, List<MealEntry>> _groupMeals(List<MealEntry> meals) {
  final grouped = {
    'Breakfast': <MealEntry>[],
    'Lunch': <MealEntry>[],
    'Dinner': <MealEntry>[],
    'Snack': <MealEntry>[],
  };
  for (final meal in meals) {
    final normalized = _normalizeMealType(meal.mealType);
    grouped.putIfAbsent(normalized, () => <MealEntry>[]);
    grouped[normalized]!.add(meal);
  }
  grouped.removeWhere((_, value) => value.isEmpty);
  return grouped;
}

Color _mealColor(String type) {
  switch (_normalizeMealType(type)) {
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

String _normalizeMealType(String type) {
  switch (type) {
    case 'Mic dejun':
      return 'Breakfast';
    case 'Pranz':
      return 'Lunch';
    case 'Cina':
      return 'Dinner';
    case 'Gustare':
      return 'Snack';
    default:
      return type;
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
    );
  }
}

class _MealTile extends StatelessWidget {
  final MealEntry meal;
  final Color color;
  final VoidCallback onTap;

  const _MealTile({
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
              width: 8,
              height: 52,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.restaurant_rounded, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${meal.calories} kcal',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatTime(meal.dateTime),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

  const _MealDetailSheet({required this.meal});

  @override
  Widget build(BuildContext context) {
    final imageBytes = meal.imageBase64 == null || meal.imageBase64!.isEmpty
        ? null
        : base64Decode(meal.imageBase64!);
    final title = _displayMealTitle(meal);
    final subtitle = _displayMealSubtitle(meal);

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
              '$subtitle • ${_formatTime(meal.dateTime)}',
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            if (imageBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.memory(
                  imageBytes,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.image_not_supported_outlined,
                  color: AppColors.muted,
                  size: 34,
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _DetailStat(
                    label: 'Calories',
                    value: '${meal.calories}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DetailStat(
                    label: 'Estimated grams',
                    value: meal.grams == null ? '--' : '${meal.grams} g',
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
            if (meal.detectedItems.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'Detected items',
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
                children: meal.detectedItems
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
          ],
        ),
      ),
    );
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

class _CalendarSheet extends StatefulWidget {
  final DateTime selectedDate;
  final Set<DateTime> markedDates;
  final ValueChanged<DateTime> onSelect;

  const _CalendarSheet({
    required this.selectedDate,
    required this.markedDates,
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
            'Select a day for your journal.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.9,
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
              final hasMeal = widget.markedDates.contains(key);
              final color = _dayColor(hasMeal, isSelected, isFuture);

              return InkWell(
                onTap: isFuture
                    ? null
                    : () {
                        widget.onSelect(key);
                        Navigator.of(context).pop();
                      },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? Border.all(color: AppColors.primary, width: 2)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayIndex',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : AppColors.primary,
                        ),
                      ),
                      if (hasMeal)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            color:
                                isSelected ? Colors.white : AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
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

  Color _dayColor(bool hasMeal, bool isSelected, bool isFuture) {
    if (isFuture) {
      return AppColors.divider.withOpacity(0.2);
    }
    if (isSelected) {
      return AppColors.accentBlue;
    }
    if (hasMeal) {
      return AppColors.accentMint.withOpacity(0.2);
    }
    return AppColors.divider.withOpacity(0.35);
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
        fontWeight: FontWeight.w700,
        color: AppColors.muted,
      ),
    );
  }
}
