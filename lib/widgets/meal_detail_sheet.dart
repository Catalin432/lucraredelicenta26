import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/meal_type.dart';
import '../models/user_entries.dart';
import '../theme/app_theme.dart';
import 'mono_card.dart';

class MealDetailsSheet extends StatelessWidget {
  final MealEntry meal;
  final VoidCallback? onDelete;

  const MealDetailsSheet({
    super.key,
    required this.meal,
    this.onDelete,
  });

  Future<void> _delete(BuildContext context) async {
    if (onDelete == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete meal'),
        content: const Text('Remove this meal from your journal and totals?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRose,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    onDelete!.call();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Meal deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageBytes = _mealImageBytes(meal);
    final title = _displayMealTitle(meal);
    final subtitle = _displayMealSubtitle(meal);
    final ingredients = _mealIngredients(meal);
    final mealType = normalizeMealType(meal.mealType);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (imageBytes != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Image.memory(
                    imageBytes,
                    width: double.infinity,
                    height: 232,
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
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MetaChip(
                              icon: Icons.restaurant_menu_rounded,
                              label: mealType,
                            ),
                            _MetaChip(
                              icon: Icons.schedule_rounded,
                              label: _formatTime(meal.dateTime),
                            ),
                            _MetaChip(
                              icon: Icons.info_outline_rounded,
                              label: subtitle,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFFBF1), Color(0xFFFFFFFF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.accentAmberSoft),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x120F172A),
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                      ],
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
                          '${meal.calories}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'kcal',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              MonoCard(
                padding: const EdgeInsets.all(18),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFFFFF), Color(0xFFF7F9FC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x120F172A),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
                child: Row(
                  children: [
                    Expanded(
                      child: _PortionInfo(
                        label: 'Saved portion',
                        value: '${meal.grams ?? 100} g',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PortionInfo(
                        label: 'Per 100g',
                        value: '${meal.resolvedCaloriesPer100g.round()} kcal',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _NutritionCard(
                      label: 'Protein',
                      value: '${meal.protein} g',
                      reference:
                          '${meal.resolvedProteinPer100g.toStringAsFixed(1)} g / 100g',
                      color: AppColors.macroProtein,
                      background: AppColors.macroProteinSoft,
                      icon: Icons.fitness_center_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _NutritionCard(
                      label: 'Carbs',
                      value: '${meal.carbs} g',
                      reference:
                          '${meal.resolvedCarbsPer100g.toStringAsFixed(1)} g / 100g',
                      color: AppColors.macroCarbs,
                      background: AppColors.macroCarbsSoft,
                      icon: Icons.grain_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _NutritionCard(
                      label: 'Fats',
                      value: '${meal.fats} g',
                      reference:
                          '${meal.resolvedFatsPer100g.toStringAsFixed(1)} g / 100g',
                      color: AppColors.macroFats,
                      background: AppColors.macroFatsSoft,
                      icon: Icons.opacity_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              MonoCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ingredients',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ingredients
                          .map(
                            (item) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSecondary,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.divider),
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
              const SizedBox(height: 20),
              Row(
                children: [
                  if (onDelete != null) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _delete(context),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Delete'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Close'),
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

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.secondary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PortionInfo extends StatelessWidget {
  final String label;
  final String value;

  const _PortionInfo({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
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
          const SizedBox(height: 5),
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

class _NutritionCard extends StatelessWidget {
  final String label;
  final String value;
  final String reference;
  final Color color;
  final Color background;
  final IconData icon;

  const _NutritionCard({
    required this.label,
    required this.value,
    required this.reference,
    required this.color,
    required this.background,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 12),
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
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            reference,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary,
              height: 1.4,
            ),
          ),
        ],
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

String _formatTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
