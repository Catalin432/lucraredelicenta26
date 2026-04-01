import 'package:flutter/material.dart';
import '../models/nutrition_plan.dart';
import '../models/user_entries.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';
import '../widgets/page_fade.dart';

class ProgressScreen extends StatelessWidget {
  final NutritionPlan plan;
  final List<WeightEntry> weightEntries;
  final List<DailyNutritionEntry> nutritionEntries;

  const ProgressScreen({
    super.key,
    required this.plan,
    required this.weightEntries,
    required this.nutritionEntries,
  });

  @override
  Widget build(BuildContext context) {
    final sortedWeights = [...weightEntries]
      ..sort((a, b) => a.date.compareTo(b.date));
    final currentWeight = sortedWeights.isNotEmpty
        ? sortedWeights.last.weight
        : plan.weightKg.toDouble();
    final startWeight =
        sortedWeights.isNotEmpty ? sortedWeights.first.weight : currentWeight;
    final targetWeight = plan.targetWeightKg.toDouble();
    final progress = _weightProgress(startWeight, currentWeight, targetWeight);
    final latestDate =
        sortedWeights.isNotEmpty ? sortedWeights.last.date : null;
    final weightSeries = _weightSeries(sortedWeights, currentWeight);
    final macroSeries = _macroSeries(nutritionEntries, plan);
    final last7Days = _last7Days();
    final nutritionStats = _nutritionStats(nutritionEntries, plan);

    return SafeArea(
      child: PageFade(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Progress',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Track your progress and nutrition.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 16),
              MonoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Current weight',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        if (latestDate != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.divider.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _formatShortDate(latestDate),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${currentWeight.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Target ${targetWeight.toStringAsFixed(0)} kg',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 10,
                        backgroundColor: AppColors.divider,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.accentBlue),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _WeightStat(
                            label: 'Start',
                            value: '${startWeight.toStringAsFixed(1)} kg',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _WeightStat(
                            label: 'Today',
                            value: '${currentWeight.toStringAsFixed(1)} kg',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _WeightStat(
                            label: 'Target',
                            value: '${targetWeight.toStringAsFixed(0)} kg',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              MonoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Weight trend (7 days)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 140,
                      child: _WeightTrendChart(values: weightSeries),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Min ${weightSeries.reduce((a, b) => a < b ? a : b).toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                        Text(
                          'Max ${weightSeries.reduce((a, b) => a > b ? a : b).toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final day in last7Days)
                          Text(
                            _shortWeekday(day),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              MonoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Macro trend (7 days)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _MacroLegend(),
                    const SizedBox(height: 12),
                    if (macroSeries.every((day) => !day.hasData))
                      const Text(
                        'No meals logged in the last 7 days.',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      )
                    else
                      SizedBox(
                        height: 140,
                        child: _MacroTrendChart(series: macroSeries),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              MonoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nutrition consistency',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: nutritionStats.onTargetRatio,
                        minHeight: 8,
                        backgroundColor: AppColors.divider,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.accentMint),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${nutritionStats.daysOnTarget}/7 days on target',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            label: 'Days logged',
                            value: '${nutritionStats.daysLogged}',
                            caption: 'of 7 days',
                            color: AppColors.accentBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatTile(
                            label: 'Avg kcal',
                            value: '${nutritionStats.averageCalories}',
                            caption: 'per day',
                            color: AppColors.accentAmber,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            label: 'Macro balance',
                            value: '${nutritionStats.macroBalance}%',
                            caption: 'near target',
                            color: AppColors.accentRose,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatTile(
                            label: 'Calorie goal',
                            value: '${plan.caloriesGoal}',
                            caption: 'kcal/day',
                            color: AppColors.accentLavender,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NutritionStats {
  final int daysLogged;
  final int daysOnTarget;
  final int averageCalories;
  final int macroBalance;
  final double onTargetRatio;

  const _NutritionStats({
    required this.daysLogged,
    required this.daysOnTarget,
    required this.averageCalories,
    required this.macroBalance,
    required this.onTargetRatio,
  });
}

class _WeightStat extends StatelessWidget {
  final String label;
  final String value;

  const _WeightStat({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.divider.withOpacity(0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.caption,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightTrendChart extends StatelessWidget {
  final List<double> values;

  const _WeightTrendChart({required this.values});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WeightTrendPainter(values: values),
    );
  }
}

class _WeightTrendPainter extends CustomPainter {
  final List<double> values;

  _WeightTrendPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) {
      return;
    }

    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final range = (maxValue - minValue).abs() < 0.1 ? 1 : maxValue - minValue;
    final stepX = size.width / (values.length - 1);

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = stepX * i;
      final normalized = (values[i] - minValue) / range;
      final y = size.height - (normalized * size.height);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..color = AppColors.accentBlue.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppColors.accentBlue
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _WeightTrendPainter oldDelegate) {
    return oldDelegate.values != values;
  }
}

class _MacroLegend extends StatelessWidget {
  const _MacroLegend();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        _LegendDot(label: 'Protein', color: AppColors.macroProtein),
        SizedBox(width: 12),
        _LegendDot(label: 'Carbs', color: AppColors.macroCarbs),
        SizedBox(width: 12),
        _LegendDot(label: 'Fats', color: AppColors.macroFats),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendDot({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _MacroTrendChart extends StatelessWidget {
  final List<_MacroDay> series;

  const _MacroTrendChart({required this.series});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MacroTrendPainter(series: series),
    );
  }
}

class _MacroTrendPainter extends CustomPainter {
  final List<_MacroDay> series;

  _MacroTrendPainter({required this.series});

  @override
  void paint(Canvas canvas, Size size) {
    if (series.length < 2) {
      return;
    }

    final maxY = 1.2;
    final stepX = size.width / (series.length - 1);

    void drawLine(List<double> values, Color color) {
      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final x = stepX * i;
        final normalized = (values[i].clamp(0, maxY)) / maxY;
        final y = size.height - (normalized * size.height);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final paint = Paint()
        ..color = color
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke;
      canvas.drawPath(path, paint);
    }

    final gridPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, size.height * 0.25),
      Offset(size.width, size.height * 0.25),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.75),
      Offset(size.width, size.height * 0.75),
      gridPaint,
    );

    drawLine(
      series.map((e) => e.proteinRatio).toList(),
      AppColors.macroProtein,
    );
    drawLine(
      series.map((e) => e.carbsRatio).toList(),
      AppColors.macroCarbs,
    );
    drawLine(
      series.map((e) => e.fatsRatio).toList(),
      AppColors.macroFats,
    );
  }

  @override
  bool shouldRepaint(covariant _MacroTrendPainter oldDelegate) {
    return oldDelegate.series != series;
  }
}

class _MacroDay {
  final double proteinRatio;
  final double carbsRatio;
  final double fatsRatio;
  final bool hasData;

  const _MacroDay({
    required this.proteinRatio,
    required this.carbsRatio,
    required this.fatsRatio,
    required this.hasData,
  });
}

double _weightProgress(double start, double current, double target) {
  if (start == target) {
    return 1;
  }
  if (target < start) {
    final total = start - target;
    final progress = (start - current) / total;
    return progress.clamp(0, 1).toDouble();
  }
  final total = target - start;
  final progress = (current - start) / total;
  return progress.clamp(0, 1).toDouble();
}

List<double> _weightSeries(List<WeightEntry> entries, double fallback) {
  final days = _last7Days();
  final map = <DateTime, double>{};
  for (final entry in entries) {
    map[_dateKey(entry.date)] = entry.weight;
  }

  var lastKnown = fallback;
  final series = <double>[];
  for (final day in days) {
    final key = _dateKey(day);
    final value = map[key];
    if (value != null) {
      lastKnown = value;
      series.add(value);
    } else {
      series.add(lastKnown);
    }
  }
  return series;
}

List<_MacroDay> _macroSeries(
  List<DailyNutritionEntry> entries,
  NutritionPlan plan,
) {
  final days = _last7Days();
  final map = <DateTime, DailyNutritionEntry>{};
  for (final entry in entries) {
    map[_dateKey(entry.date)] = entry;
  }

  return days.map((day) {
    final entry = map[_dateKey(day)];
    if (entry == null) {
      return const _MacroDay(
        proteinRatio: 0,
        carbsRatio: 0,
        fatsRatio: 0,
        hasData: false,
      );
    }
    return _MacroDay(
      proteinRatio: _macroRatio(entry.protein, plan.proteinGrams),
      carbsRatio: _macroRatio(entry.carbs, plan.carbsGrams),
      fatsRatio: _macroRatio(entry.fats, plan.fatsGrams),
      hasData: entry.calories > 0,
    );
  }).toList();
}

double _macroRatio(int value, int goal) {
  if (goal <= 0) {
    return 0;
  }
  return value / goal;
}

List<DateTime> _last7Days() {
  final now = DateTime.now();
  return List.generate(7, (index) {
    final date = now.subtract(Duration(days: 6 - index));
    return DateTime(date.year, date.month, date.day);
  });
}

String _shortWeekday(DateTime date) {
  const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  return labels[date.weekday - 1];
}

DateTime _dateKey(DateTime date) => DateTime(date.year, date.month, date.day);

String _formatShortDate(DateTime date) {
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
  return '${date.day} ${months[date.month - 1]}';
}

_NutritionStats _nutritionStats(
  List<DailyNutritionEntry> entries,
  NutritionPlan plan,
) {
  final days = _last7Days();
  final map = <DateTime, DailyNutritionEntry>{};
  for (final entry in entries) {
    map[_dateKey(entry.date)] = entry;
  }

  int daysLogged = 0;
  int daysOnTarget = 0;
  int totalCalories = 0;
  double macroBalanceTotal = 0;

  for (final day in days) {
    final entry = map[_dateKey(day)];
    if (entry == null || entry.calories == 0) {
      continue;
    }
    daysLogged += 1;
    totalCalories += entry.calories;

    final lower = (plan.caloriesGoal * 0.9).round();
    final upper = (plan.caloriesGoal * 1.1).round();
    if (entry.calories >= lower && entry.calories <= upper) {
      daysOnTarget += 1;
    }

    final proteinRatio = _macroRatio(entry.protein, plan.proteinGrams);
    final carbsRatio = _macroRatio(entry.carbs, plan.carbsGrams);
    final fatsRatio = _macroRatio(entry.fats, plan.fatsGrams);
    final avgRatio = (proteinRatio + carbsRatio + fatsRatio) / 3;
    macroBalanceTotal += avgRatio.clamp(0, 1.2);
  }

  final averageCalories =
      daysLogged == 0 ? 0 : (totalCalories / daysLogged).round();
  final macroBalance =
      daysLogged == 0 ? 0 : ((macroBalanceTotal / daysLogged) * 100).round();
  final onTargetRatio = daysLogged == 0 ? 0.0 : daysOnTarget / daysLogged;

  return _NutritionStats(
    daysLogged: daysLogged,
    daysOnTarget: daysOnTarget,
    averageCalories: averageCalories,
    macroBalance: macroBalance,
    onTargetRatio: onTargetRatio,
  );
}
