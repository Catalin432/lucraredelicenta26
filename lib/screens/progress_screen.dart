import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/nutrition_history.dart';
import '../models/meal_type.dart';
import '../models/nutrition_plan.dart';
import '../models/user_entries.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';
import '../widgets/page_fade.dart';

class ProgressScreen extends StatelessWidget {
  final NutritionPlan plan;
  final List<WeightEntry> weightEntries;
  final List<DailyNutritionEntry> nutritionEntries;
  final List<MealEntry> meals;

  const ProgressScreen({
    super.key,
    required this.plan,
    required this.weightEntries,
    required this.nutritionEntries,
    required this.meals,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveNutritionEntries = mergedNutritionEntries(
      nutritionEntries,
      meals,
    );
    final last7Days = _last7Days();
    final sortedWeights = [...weightEntries]
      ..sort((a, b) => a.date.compareTo(b.date));
    final currentWeight = sortedWeights.isNotEmpty
        ? sortedWeights.last.weight
        : plan.weightKg.toDouble();
    final startWeight =
        sortedWeights.isNotEmpty ? sortedWeights.first.weight : currentWeight;
    final targetWeight = plan.targetWeightKg.toDouble();
    final latestDate =
        sortedWeights.isNotEmpty ? sortedWeights.last.date : null;
    final weeklyChange = currentWeight - startWeight;
    final weightSeries = _weightSeries(sortedWeights, currentWeight);
    final calorieSeries = _calorieSeries(effectiveNutritionEntries, plan);
    final macroSeries = _macroSeries(effectiveNutritionEntries);
    final nutritionStats = _nutritionStats(effectiveNutritionEntries, plan);
    final weeklyScore = _buildWeeklyScore(nutritionStats, macroSeries, plan);
    final macroHighlights = _buildMacroHighlights(macroSeries, last7Days);
    final mealDistribution = _buildMealDistribution(meals, last7Days);
    final bestWorstDay = _buildBestWorstDay(calorieSeries, plan.caloriesGoal);

    return SafeArea(
      child: PageFade(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFFFFF), Color(0xFFF5F8FB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: AppColors.divider),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x120F172A),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Progress',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Your weekly performance, trends, and nutrition signals in one place.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _WeeklySnapshotCard(
                plan: plan,
                currentWeight: currentWeight,
                targetWeight: targetWeight,
                weeklyChange: weeklyChange,
                averageCalories: nutritionStats.averageCalories,
                daysOnTarget: nutritionStats.daysOnTarget,
              ),
              const SizedBox(height: 18),
              _WeeklyScoreCard(score: weeklyScore),
              const SizedBox(height: 18),
              _CaloriesOverviewStrip(series: calorieSeries),
              const SizedBox(height: 18),
              _CurrentWeightCard(
                currentWeight: currentWeight,
                startWeight: startWeight,
                targetWeight: targetWeight,
                progress:
                    _weightProgress(startWeight, currentWeight, targetWeight),
                latestDate: latestDate,
              ),
              const SizedBox(height: 18),
              MonoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Weight trend',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Your 7-day weight movement across the full week.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _WeightTrendChart(
                      values: weightSeries,
                      labels: last7Days.map(_shortWeekday).toList(),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ChartValueChip(
                            label: 'Min',
                            value:
                                '${weightSeries.reduce(math.min).toStringAsFixed(1)} kg',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ChartValueChip(
                            label: 'Max',
                            value:
                                '${weightSeries.reduce(math.max).toStringAsFixed(1)} kg',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ChartValueChip(
                            label: 'Latest',
                            value: '${weightSeries.last.toStringAsFixed(1)} kg',
                            accent: AppColors.accentBlue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              MonoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Macro trend',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Daily macro totals in grams across the last 7 days.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const _MacroLegend(),
                    const SizedBox(height: 16),
                    if (macroSeries.every((day) => !day.hasData))
                      const Text(
                        'No macro data in the last 7 days.',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      )
                    else
                      _MacroBarChart(
                        series: macroSeries,
                        labels: last7Days.map(_shortWeekday).toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _MealDistributionCard(items: mealDistribution),
              const SizedBox(height: 18),
              _BestWorstDayCard(data: bestWorstDay),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _MacroSummaryBadge(
                      label: 'Protein peak',
                      color: AppColors.macroProtein,
                      value: macroHighlights[0].value,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroSummaryBadge(
                      label: 'Carbs peak',
                      color: AppColors.macroCarbs,
                      value: macroHighlights[1].value,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroSummaryBadge(
                      label: 'Fats peak',
                      color: AppColors.macroFats,
                      value: macroHighlights[2].value,
                    ),
                  ),
                ],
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
  final int calorieAccuracy;
  final int macroBalance;

  const _NutritionStats({
    required this.daysLogged,
    required this.daysOnTarget,
    required this.averageCalories,
    required this.calorieAccuracy,
    required this.macroBalance,
  });
}

enum _CalorieStatus { noData, onTarget, aboveTarget }

class _CalorieDay {
  final DateTime date;
  final String weekday;
  final String fullWeekday;
  final int calories;
  final String label;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;
  final _CalorieStatus status;

  const _CalorieDay({
    required this.date,
    required this.weekday,
    required this.fullWeekday,
    required this.calories,
    required this.label,
    required this.color,
    required this.backgroundColor,
    required this.borderColor,
    required this.status,
  });
}

class _MacroDay {
  final DateTime date;
  final int protein;
  final int carbs;
  final int fats;
  final bool hasData;

  const _MacroDay({
    required this.date,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.hasData,
  });
}

class _WeeklyScoreData {
  final int score;
  final double progress;
  final String caloriesStatus;
  final String proteinStatus;
  final String carbsStatus;
  final String fatsStatus;

  const _WeeklyScoreData({
    required this.score,
    required this.progress,
    required this.caloriesStatus,
    required this.proteinStatus,
    required this.carbsStatus,
    required this.fatsStatus,
  });
}

class _MealDistributionItem {
  final String label;
  final int calories;
  final double progress;
  final double share;
  final Color color;
  final String? note;

  const _MealDistributionItem({
    required this.label,
    required this.calories,
    required this.progress,
    required this.share,
    required this.color,
    this.note,
  });
}

class _BestWorstDayData {
  final _CalorieDay? best;
  final _CalorieDay? worst;

  const _BestWorstDayData({
    required this.best,
    required this.worst,
  });
}

class _MacroHighlight {
  final String label;
  final String value;
  final Color color;

  const _MacroHighlight({
    required this.label,
    required this.value,
    required this.color,
  });
}

class _WeeklySnapshotCard extends StatelessWidget {
  final NutritionPlan plan;
  final double currentWeight;
  final double targetWeight;
  final double weeklyChange;
  final int averageCalories;
  final int daysOnTarget;

  const _WeeklySnapshotCard({
    required this.plan,
    required this.currentWeight,
    required this.targetWeight,
    required this.weeklyChange,
    required this.averageCalories,
    required this.daysOnTarget,
  });

  @override
  Widget build(BuildContext context) {
    final changeText = weeklyChange <= 0
        ? '${weeklyChange.abs().toStringAsFixed(1)} kg down'
        : '${weeklyChange.toStringAsFixed(1)} kg up';

    return MonoCard(
      padding: const EdgeInsets.all(18),
      gradient: const LinearGradient(
        colors: <Color>[Color(0xFFFFFFFF), Color(0xFFF5F8FB)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      boxShadow: AppShadows.floating,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.accentBlueSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.auto_graph_rounded,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      '7-day snapshot',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'A compact read on this week\'s weight and nutrition.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current weight',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${currentWeight.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Text(
                  'Target ${targetWeight.toStringAsFixed(0)} kg',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SnapshotMetric(
                  label: 'Weekly change',
                  value: changeText,
                  color: weeklyChange <= 0
                      ? AppColors.accentMint
                      : AppColors.accentRose,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SnapshotMetric(
                  label: 'Average',
                  value: '$averageCalories kcal',
                  color: AppColors.accentAmber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SnapshotMetric(
                  label: 'On target',
                  value: '$daysOnTarget of 7 days',
                  color: AppColors.accentMint,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SnapshotMetric(
                  label: 'Goal',
                  value: '${plan.caloriesGoal} kcal/day',
                  color: AppColors.accentBlue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SnapshotMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SnapshotMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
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
          const SizedBox(height: 6),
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

class _WeeklyScoreCard extends StatelessWidget {
  final _WeeklyScoreData score;

  const _WeeklyScoreCard({
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Weekly score',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'A compact score based on calorie accuracy and macro balance.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${score.score}',
                style: const TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  height: 1,
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  '/ 100',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _GradientScoreBar(progress: score.progress),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _ScoreBreakdownChip(
                label: 'Calories',
                value: score.caloriesStatus,
              ),
              _ScoreBreakdownChip(
                label: 'Protein',
                value: score.proteinStatus,
              ),
              _ScoreBreakdownChip(
                label: 'Carbs',
                value: score.carbsStatus,
              ),
              _ScoreBreakdownChip(
                label: 'Fats',
                value: score.fatsStatus,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GradientScoreBar extends StatelessWidget {
  final double progress;

  const _GradientScoreBar({
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth * progress.clamp(0.0, 1.0);
        return Container(
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFE05B4B),
                        Color(0xFFF0B44C),
                        Color(0xFF22A76A),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: width,
                right: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface.withOpacity(0.68),
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(999),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScoreBreakdownChip extends StatelessWidget {
  final String label;
  final String value;

  const _ScoreBreakdownChip({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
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

class _CaloriesOverviewStrip extends StatelessWidget {
  final List<_CalorieDay> series;

  const _CaloriesOverviewStrip({
    required this.series,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      padding: const EdgeInsets.all(16),
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily calories',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Quick daily status for the last 7 days.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < series.length; index++) ...[
                  _CalorieDayCard(day: series[index]),
                  if (index != series.length - 1) const SizedBox(width: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalorieDayCard extends StatelessWidget {
  final _CalorieDay day;

  const _CalorieDayCard({
    required this.day,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 94,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: day.backgroundColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: day.borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            day.weekday,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            day.calories == 0 ? '--' : '${day.calories}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'kcal',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              day.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: day.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentWeightCard extends StatelessWidget {
  final double currentWeight;
  final double startWeight;
  final double targetWeight;
  final double progress;
  final DateTime? latestDate;

  const _CurrentWeightCard({
    required this.currentWeight,
    required this.startWeight,
    required this.targetWeight,
    required this.progress,
    required this.latestDate,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Current weight',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              if (latestDate != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _formatShortDate(latestDate!),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${currentWeight.toStringAsFixed(1)} kg',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              Text(
                'Goal ${targetWeight.toStringAsFixed(0)} kg',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppColors.divider,
              valueColor: const AlwaysStoppedAnimation(AppColors.accentBlue),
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
              const SizedBox(width: 10),
              Expanded(
                child: _WeightStat(
                  label: 'Latest',
                  value: '${currentWeight.toStringAsFixed(1)} kg',
                ),
              ),
              const SizedBox(width: 10),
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
    );
  }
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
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
          const SizedBox(height: 6),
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

class _ChartValueChip extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;

  const _ChartValueChip({
    required this.label,
    required this.value,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final tone = accent ?? AppColors.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: tone.withOpacity(0.08),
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
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: tone,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightTrendChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;

  const _WeightTrendChart({
    required this.values,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const chartHeight = 184.0;
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width - 40;

        return Column(
          children: [
            RepaintBoundary(
              child: CustomPaint(
                size: Size(width, chartHeight),
                painter: _WeightTrendPainter(values: values),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final label in labels)
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WeightTrendPainter extends CustomPainter {
  final List<double> values;

  _WeightTrendPainter({
    required this.values,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0 || size.height <= 0) {
      return;
    }

    const horizontalPadding = 10.0;
    const topPadding = 14.0;
    const bottomPadding = 20.0;
    final chartRect = Rect.fromLTWH(
      horizontalPadding,
      topPadding,
      size.width - (horizontalPadding * 2),
      size.height - topPadding - bottomPadding,
    );

    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final safeRange = (maxValue - minValue).abs();
    final range = safeRange < 0.15 ? 0.6 : safeRange * 1.25;
    final baseValue = minValue - ((range - safeRange) / 2);
    final stepX = chartRect.width / (values.length - 1);

    final gridPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (final factor in [0.0, 0.33, 0.66, 1.0]) {
      final y = chartRect.bottom - (chartRect.height * factor);
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
    }

    final points = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final normalized = ((values[index] - baseValue) / range).clamp(0.0, 1.0);
      final x = chartRect.left + (stepX * index);
      final y = chartRect.bottom - (normalized * chartRect.height);
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      linePath.lineTo(points[index].dx, points[index].dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(chartRect.right, chartRect.bottom)
      ..lineTo(chartRect.left, chartRect.bottom)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.accentBlue.withOpacity(0.18),
          AppColors.accentBlue.withOpacity(0.02),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(chartRect)
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppColors.accentBlue
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    final pointFill = Paint()..color = AppColors.accentBlue;
    final pointBorder = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (var index = 0; index < points.length; index++) {
      final point = points[index];
      final isToday = index == points.length - 1;
      if (isToday) {
        canvas.drawCircle(
          point,
          9,
          Paint()..color = AppColors.accentBlue.withOpacity(0.18),
        );
      }
      canvas.drawCircle(point, isToday ? 5 : 4, pointFill);
      canvas.drawCircle(point, isToday ? 5 : 4, pointBorder);
    }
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
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: const [
        _LegendDot(label: 'Protein', color: AppColors.macroProtein),
        _LegendDot(label: 'Carbs', color: AppColors.macroCarbs),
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
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _MacroSummaryBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroSummaryBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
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

class _MacroBarChart extends StatelessWidget {
  final List<_MacroDay> series;
  final List<String> labels;

  const _MacroBarChart({
    required this.series,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const chartHeight = 188.0;
        const axisWidth = 36.0;
        final maxMacro = _maxMacroValue(series);
        final midMacro = (maxMacro / 2).round();
        final totalWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width - 40;
        final width = math.max(0.0, totalWidth - axisWidth);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: axisWidth,
                  height: chartHeight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${maxMacro.round()}g',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                      Text(
                        '${midMacro}g',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                      Text(
                        '0g',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size(width, chartHeight),
                      painter: _MacroBarChartPainter(
                        series: series,
                        maxValue: maxMacro,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: axisWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final label in labels)
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MacroBarChartPainter extends CustomPainter {
  final List<_MacroDay> series;
  final double maxValue;

  _MacroBarChartPainter({
    required this.series,
    required this.maxValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    const horizontalPadding = 10.0;
    const topPadding = 14.0;
    const bottomPadding = 20.0;

    final chartRect = Rect.fromLTWH(
      horizontalPadding,
      topPadding,
      size.width - (horizontalPadding * 2),
      size.height - topPadding - bottomPadding,
    );

    final gridPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (final factor in [0.0, 0.33, 0.66, 1.0]) {
      final y = chartRect.bottom - (chartRect.height * factor);
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
    }

    final dayWidth = chartRect.width / series.length;
    const groupGap = 4.0;
    final totalBarWidth = math.min(26.0, dayWidth - 10);
    final barWidth = math.max(4.0, (totalBarWidth - (groupGap * 2)) / 3);

    for (var index = 0; index < series.length; index++) {
      final day = series[index];
      final groupCenter = chartRect.left + (dayWidth * index) + (dayWidth / 2);
      if (index == series.length - 1) {
        final highlightRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(groupCenter, chartRect.center.dy),
            width: dayWidth * 0.86,
            height: chartRect.height + 10,
          ),
          const Radius.circular(14),
        );
        canvas.drawRRect(
          highlightRect,
          Paint()..color = AppColors.accentBlue.withOpacity(0.04),
        );
      }

      final startX = groupCenter - ((barWidth * 3) + (groupGap * 2)) / 2;
      final values = [
        day.protein.toDouble(),
        day.carbs.toDouble(),
        day.fats.toDouble(),
      ];
      final colors = [
        AppColors.macroProtein,
        AppColors.macroCarbs,
        AppColors.macroFats,
      ];

      for (var barIndex = 0; barIndex < values.length; barIndex++) {
        final barHeight = maxValue <= 0
            ? 0.0
            : chartRect.height * (values[barIndex] / maxValue);
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            startX + ((barWidth + groupGap) * barIndex),
            chartRect.bottom - barHeight,
            barWidth,
            barHeight,
          ),
          const Radius.circular(5),
        );
        canvas.drawRRect(rect, Paint()..color = colors[barIndex]);
      }

      if (!day.hasData) {
        canvas.drawCircle(
          Offset(groupCenter, chartRect.bottom - 4),
          2.5,
          Paint()..color = AppColors.mutedSoft,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MacroBarChartPainter oldDelegate) {
    return oldDelegate.series != series || oldDelegate.maxValue != maxValue;
  }
}

class _MealDistributionCard extends StatelessWidget {
  final List<_MealDistributionItem> items;

  const _MealDistributionCard({
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Meal distribution',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'How your weekly calories were split across meals.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 16),
          for (var index = 0; index < items.length; index++) ...[
            _MealDistributionRow(item: items[index]),
            if (index != items.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _MealDistributionRow extends StatelessWidget {
  final _MealDistributionItem item;

  const _MealDistributionRow({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                item.label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
            Text(
              '${item.calories} kcal',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: item.progress,
            minHeight: 10,
            backgroundColor: AppColors.surfaceSecondary,
            valueColor: AlwaysStoppedAnimation(item.color),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${(item.share * 100).round()}% of logged calories',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        ),
        if (item.note != null) ...[
          const SizedBox(height: 6),
          Text(
            item.note!,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: item.color,
            ),
          ),
        ],
      ],
    );
  }
}

class _BestWorstDayCard extends StatelessWidget {
  final _BestWorstDayData data;

  const _BestWorstDayCard({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Best vs worst day',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          _DayComparisonRow(
            title: 'Best',
            day: data.best,
            color: AppColors.accentMint,
          ),
          const SizedBox(height: 12),
          _DayComparisonRow(
            title: 'Worst',
            day: data.worst,
            color: AppColors.accentRose,
          ),
        ],
      ),
    );
  }
}

class _DayComparisonRow extends StatelessWidget {
  final String title;
  final _CalorieDay? day;
  final Color color;

  const _DayComparisonRow({
    required this.title,
    required this.day,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  day == null ? 'No data' : day!.fullWeekday,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            day == null ? '--' : '${day!.calories} kcal',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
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

double _maxMacroValue(List<_MacroDay> series) {
  var maxValue = 0;
  for (final day in series) {
    maxValue = math.max(maxValue, day.protein);
    maxValue = math.max(maxValue, day.carbs);
    maxValue = math.max(maxValue, day.fats);
  }
  if (maxValue <= 0) {
    return 100;
  }
  return (maxValue * 1.15).ceilToDouble();
}

List<double> _weightSeries(List<WeightEntry> entries, double fallback) {
  final days = _last7Days();
  final map = <DateTime, double>{};
  for (final entry in entries) {
    map[_dateKey(entry.date)] = entry.weight;
  }

  var lastKnown = fallback;
  return days.map((day) {
    final value = map[_dateKey(day)];
    if (value != null) {
      lastKnown = value;
      return value;
    }
    return lastKnown;
  }).toList();
}

List<_CalorieDay> _calorieSeries(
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
    final calories = entry?.calories ?? 0;
    if (calories == 0) {
      return _CalorieDay(
        date: day,
        weekday: _shortWeekday(day),
        fullWeekday: _weekdayName(day),
        calories: 0,
        label: 'No data',
        color: AppColors.mutedSoft,
        backgroundColor: AppColors.surfaceSecondary,
        borderColor: AppColors.divider,
        status: _CalorieStatus.noData,
      );
    }
    if (calories > plan.caloriesGoal) {
      return _CalorieDay(
        date: day,
        weekday: _shortWeekday(day),
        fullWeekday: _weekdayName(day),
        calories: calories,
        label: 'Above',
        color: AppColors.accentRose,
        backgroundColor: AppColors.accentRoseSoft,
        borderColor: AppColors.accentRose.withOpacity(0.18),
        status: _CalorieStatus.aboveTarget,
      );
    }
    return _CalorieDay(
      date: day,
      weekday: _shortWeekday(day),
      fullWeekday: _weekdayName(day),
      calories: calories,
      label: 'On target',
      color: AppColors.accentMint,
      backgroundColor: AppColors.accentMintSoft,
      borderColor: AppColors.accentMint.withOpacity(0.18),
      status: _CalorieStatus.onTarget,
    );
  }).toList();
}

List<_MacroDay> _macroSeries(
  List<DailyNutritionEntry> entries,
) {
  final days = _last7Days();
  final map = <DateTime, DailyNutritionEntry>{};
  for (final entry in entries) {
    map[_dateKey(entry.date)] = entry;
  }

  return days.map((day) {
    final entry = map[_dateKey(day)];
    if (entry == null) {
      return _MacroDay(
        date: day,
        protein: 0,
        carbs: 0,
        fats: 0,
        hasData: false,
      );
    }

    return _MacroDay(
      date: day,
      protein: entry.protein,
      carbs: entry.carbs,
      fats: entry.fats,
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

_NutritionStats _nutritionStats(
  List<DailyNutritionEntry> entries,
  NutritionPlan plan,
) {
  final days = _last7Days();
  final map = <DateTime, DailyNutritionEntry>{};
  for (final entry in entries) {
    map[_dateKey(entry.date)] = entry;
  }

  var daysLogged = 0;
  var daysOnTarget = 0;
  var totalCalories = 0;
  var totalAccuracy = 0.0;
  var macroBalanceTotal = 0.0;

  for (final day in days) {
    final entry = map[_dateKey(day)];
    if (entry == null || entry.calories == 0) {
      continue;
    }

    daysLogged += 1;
    totalCalories += entry.calories;
    if (entry.calories <= plan.caloriesGoal) {
      daysOnTarget += 1;
    }

    final calorieDeviation =
        ((entry.calories - plan.caloriesGoal).abs() / plan.caloriesGoal);
    totalAccuracy += (1 - calorieDeviation).clamp(0.0, 1.0);

    final proteinRatio = _macroRatio(entry.protein, plan.proteinGrams);
    final carbsRatio = _macroRatio(entry.carbs, plan.carbsGrams);
    final fatsRatio = _macroRatio(entry.fats, plan.fatsGrams);
    final macroAccuracy = [
      1 - (proteinRatio - 1).abs(),
      1 - (carbsRatio - 1).abs(),
      1 - (fatsRatio - 1).abs(),
    ].map((value) => value.clamp(0.0, 1.0)).toList();
    macroBalanceTotal +=
        (macroAccuracy.reduce((a, b) => a + b) / macroAccuracy.length);
  }

  return _NutritionStats(
    daysLogged: daysLogged,
    daysOnTarget: daysOnTarget,
    averageCalories: daysLogged == 0 ? 0 : (totalCalories / daysLogged).round(),
    calorieAccuracy:
        daysLogged == 0 ? 0 : ((totalAccuracy / daysLogged) * 100).round(),
    macroBalance:
        daysLogged == 0 ? 0 : ((macroBalanceTotal / daysLogged) * 100).round(),
  );
}

_WeeklyScoreData _buildWeeklyScore(
  _NutritionStats stats,
  List<_MacroDay> macroSeries,
  NutritionPlan plan,
) {
  final daysOnTargetScore = ((stats.daysOnTarget / 7) * 100).round();
  final totalScore = ((daysOnTargetScore * 0.4) +
          (stats.calorieAccuracy * 0.35) +
          (stats.macroBalance * 0.25))
      .round()
      .clamp(0, 100);

  var proteinRatioTotal = 0.0;
  var carbsRatioTotal = 0.0;
  var fatsRatioTotal = 0.0;
  var loggedDays = 0;

  for (final day in macroSeries) {
    if (!day.hasData) {
      continue;
    }
    loggedDays += 1;
    proteinRatioTotal += _macroRatio(day.protein, plan.proteinGrams);
    carbsRatioTotal += _macroRatio(day.carbs, plan.carbsGrams);
    fatsRatioTotal += _macroRatio(day.fats, plan.fatsGrams);
  }

  final proteinAverage = loggedDays == 0 ? 0.0 : proteinRatioTotal / loggedDays;
  final carbsAverage = loggedDays == 0 ? 0.0 : carbsRatioTotal / loggedDays;
  final fatsAverage = loggedDays == 0 ? 0.0 : fatsRatioTotal / loggedDays;

  return _WeeklyScoreData(
    score: totalScore,
    progress: totalScore / 100,
    caloriesStatus: stats.daysOnTarget >= 4 ? 'good' : 'over',
    proteinStatus: proteinAverage >= 0.9 ? 'good' : 'low',
    carbsStatus: carbsAverage > 1.05 ? 'high' : 'normal',
    fatsStatus: fatsAverage > 1.1 ? 'high' : 'normal',
  );
}

List<_MacroHighlight> _buildMacroHighlights(
  List<_MacroDay> macroSeries,
  List<DateTime> days,
) {
  return [
    _macroHighlight(
      label: 'Protein peak',
      color: AppColors.macroProtein,
      values: macroSeries.map((day) => day.protein.toDouble()).toList(),
      days: days,
      suffix: 'g',
    ),
    _macroHighlight(
      label: 'Carbs peak',
      color: AppColors.macroCarbs,
      values: macroSeries.map((day) => day.carbs.toDouble()).toList(),
      days: days,
      suffix: 'g',
    ),
    _macroHighlight(
      label: 'Fats peak',
      color: AppColors.macroFats,
      values: macroSeries.map((day) => day.fats.toDouble()).toList(),
      days: days,
      suffix: 'g',
    ),
  ];
}

_MacroHighlight _macroHighlight({
  required String label,
  required Color color,
  required List<double> values,
  required List<DateTime> days,
  required String suffix,
}) {
  if (values.isEmpty) {
    return _MacroHighlight(label: label, value: 'No data', color: color);
  }

  final peak = values.reduce(math.max);
  if (peak <= 0) {
    return _MacroHighlight(label: label, value: 'No data', color: color);
  }

  final index = values.indexOf(peak);
  return _MacroHighlight(
    label: label,
    value: '${_shortWeekday(days[index])} ${peak.round()}$suffix',
    color: color,
  );
}

List<_MealDistributionItem> _buildMealDistribution(
  List<MealEntry> meals,
  List<DateTime> days,
) {
  final dayKeys = days.map(_dateKey).toSet();
  final totals = <String, int>{
    'Breakfast': 0,
    'Lunch': 0,
    'Dinner': 0,
    'Snack': 0,
  };

  for (final meal in meals) {
    if (!dayKeys.contains(_dateKey(meal.dateTime))) {
      continue;
    }
    final key = normalizeMealType(meal.mealType);
    totals.update(key, (current) => current + meal.calories,
        ifAbsent: () => meal.calories);
  }

  final totalCalories = totals.values.fold<int>(0, (sum, value) => sum + value);
  final maxCalories = totals.values.fold<int>(0, math.max);
  const mealColors = <String, Color>{
    'Breakfast': AppColors.macroProtein,
    'Lunch': AppColors.macroCarbs,
    'Dinner': AppColors.macroFats,
    'Snack': AppColors.secondary,
  };

  return totals.entries.map((entry) {
    final share = totalCalories == 0 ? 0.0 : entry.value / totalCalories;
    final progress = maxCalories == 0 ? 0.0 : entry.value / maxCalories;
    String? note;
    if (entry.key == 'Dinner' && share >= 0.36) {
      note = 'Largest calorie block';
    } else if (entry.key == 'Snack' && share >= 0.18) {
      note = 'Snacks ran high';
    }
    return _MealDistributionItem(
      label: entry.key,
      calories: entry.value,
      progress: progress,
      share: share,
      color: mealColors[entry.key] ?? AppColors.secondary,
      note: note,
    );
  }).toList();
}

_BestWorstDayData _buildBestWorstDay(
  List<_CalorieDay> days,
  int calorieGoal,
) {
  final loggedDays = days.where((day) => day.calories > 0).toList();
  if (loggedDays.isEmpty) {
    return const _BestWorstDayData(best: null, worst: null);
  }

  loggedDays.sort((a, b) {
    final diffA = (a.calories - calorieGoal).abs();
    final diffB = (b.calories - calorieGoal).abs();
    if (diffA == diffB) {
      return a.calories.compareTo(b.calories);
    }
    return diffA.compareTo(diffB);
  });
  final best = loggedDays.first;
  final worst = loggedDays.reduce(
    (current, next) => (next.calories - calorieGoal).abs() >
            (current.calories - calorieGoal).abs()
        ? next
        : current,
  );

  return _BestWorstDayData(best: best, worst: worst);
}

List<DateTime> _last7Days() {
  final now = DateTime.now();
  return List.generate(7, (index) {
    final date = now.subtract(Duration(days: 7 - index));
    return DateTime(date.year, date.month, date.day);
  });
}

DateTime _dateKey(DateTime date) => DateTime(date.year, date.month, date.day);

String _shortWeekday(DateTime date) {
  const labels = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  return labels[date.weekday - 1];
}

String _weekdayName(DateTime date) {
  const labels = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return labels[date.weekday - 1];
}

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
