import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/analyzed_meal.dart';
import '../models/nutrition_plan.dart';
import '../models/user_entries.dart';
import 'macro_goals_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';
import '../widgets/page_fade.dart';

class HomeScreen extends StatefulWidget {
  final NutritionPlan plan;
  final WeightEntry? latestWeight;
  final DailyNutritionEntry todayEntry;
  final ValueChanged<MacroGoals> onUpdateGoals;
  final ValueChanged<WeightEntry> onAddWeight;
  final ValueChanged<NutritionDelta> onAddNutrition;
  final ValueChanged<MealEntry> onAddMeal;
  final Future<AnalyzedMeal> Function({
    required List<int> imageBytes,
    required String fileName,
  }) onAnalyzeMealImage;

  const HomeScreen({
    super.key,
    required this.plan,
    required this.latestWeight,
    required this.todayEntry,
    required this.onUpdateGoals,
    required this.onAddWeight,
    required this.onAddNutrition,
    required this.onAddMeal,
    required this.onAnalyzeMealImage,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _manualNameController = TextEditingController();
  final _manualCaloriesController = TextEditingController();
  final _manualProteinController = TextEditingController();
  final _manualCarbsController = TextEditingController();
  final _manualFatsController = TextEditingController();
  final _weightController = TextEditingController();
  final _picker = ImagePicker();

  int _consumedCalories = 0;
  int? _consumedProtein;
  int? _consumedCarbs;
  int? _consumedFats;
  bool _isAnalyzingImage = false;
  String _analysisSource = '';

  @override
  void initState() {
    super.initState();
    _consumedCalories = widget.todayEntry.calories;
    _consumedProtein = widget.todayEntry.protein;
    _consumedCarbs = widget.todayEntry.carbs;
    _consumedFats = widget.todayEntry.fats;
  }

  @override
  void dispose() {
    _manualNameController.dispose();
    _manualCaloriesController.dispose();
    _manualProteinController.dispose();
    _manualCarbsController.dispose();
    _manualFatsController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    }
    if (hour < 18) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  int _caloriesLeft() => widget.plan.caloriesGoal - _consumedCalories;

  String _calorieStatus() {
    final left = _caloriesLeft();
    if (left > 0) {
      return '$left kcal left today';
    }
    if (left == 0) {
      return 'You reached today\'s goal';
    }
    return '${left.abs()} kcal over target';
  }

  String _normalizedAnalyzedTitle(AnalyzedMeal meal) {
    final rawTitle = meal.title.trim();
    if (!_looksLikeNutrientLabel(rawTitle) && rawTitle.isNotEmpty) {
      return rawTitle;
    }

    final cleanedDetected = meal.detectedItems
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty && !_looksLikeNutrientLabel(item))
        .toList();
    if (cleanedDetected.isNotEmpty) {
      return cleanedDetected.take(3).join(', ');
    }

    return 'Detected meal';
  }

  bool _looksLikeNutrientLabel(String value) {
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

  void _applyMeal({
    required String title,
    String? subtitle,
    required int calories,
    required int protein,
    required int carbs,
    required int fats,
    String? imageBase64,
    int? grams,
    List<String> detectedItems = const [],
  }) {
    final now = DateTime.now();
    final resolvedSubtitle = subtitle ?? 'Added manually';
    setState(() {
      _consumedCalories += calories;
      _consumedProtein = (_consumedProtein ?? 0) + protein;
      _consumedCarbs = (_consumedCarbs ?? 0) + carbs;
      _consumedFats = (_consumedFats ?? 0) + fats;
    });
    widget.onAddNutrition(
      NutritionDelta(
        calories: calories,
        protein: protein,
        carbs: carbs,
        fats: fats,
      ),
    );
    widget.onAddMeal(
      MealEntry(
        dateTime: now,
        title: title,
        subtitle: resolvedSubtitle,
        mealType: _mealTypeForTime(now),
        calories: calories,
        protein: protein,
        carbs: carbs,
        fats: fats,
        imageBase64: imageBase64,
        grams: grams,
        detectedItems: detectedItems,
      ),
    );
  }

  Future<void> _pickImage({
    required ImageSource source,
    required String subtitle,
  }) async {
    if (_isAnalyzingImage) {
      return;
    }

    final image = await _picker.pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 82,
    );
    if (image == null) {
      return;
    }

    setState(() {
      _isAnalyzingImage = true;
      _analysisSource = source == ImageSource.camera ? 'camera' : 'gallery';
    });

    try {
      final imageBytes = await image.readAsBytes();
      final meal = await widget.onAnalyzeMealImage(
        imageBytes: imageBytes,
        fileName: image.name,
      );

      if (!mounted) {
        return;
      }

      _applyMeal(
        title: _normalizedAnalyzedTitle(meal),
        subtitle: subtitle,
        calories: meal.calories,
        protein: meal.protein,
        carbs: meal.carbs,
        fats: meal.fats,
        imageBase64: base64Encode(imageBytes),
        grams: meal.grams,
        detectedItems: meal.detectedItems,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Analysis complete: ${meal.title} (${meal.calories} kcal)',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      final text = error.toString().replaceFirst('Exception: ', '').trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(text.isEmpty ? 'Meal analysis failed.' : text),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzingImage = false;
          _analysisSource = '';
        });
      }
    }
  }

  void _addManualMeal() {
    final name = _manualNameController.text.trim();
    final calories = int.tryParse(_manualCaloriesController.text.trim());
    final protein = int.tryParse(_manualProteinController.text.trim());
    final carbs = int.tryParse(_manualCarbsController.text.trim());
    final fats = int.tryParse(_manualFatsController.text.trim());

    if (name.isEmpty ||
        calories == null ||
        protein == null ||
        carbs == null ||
        fats == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill in all meal fields.')),
      );
      return;
    }

    _applyMeal(
      title: name,
      subtitle: 'Added manually',
      calories: calories,
      protein: protein,
      carbs: carbs,
      fats: fats,
    );

    _manualNameController.clear();
    _manualCaloriesController.clear();
    _manualProteinController.clear();
    _manualCarbsController.clear();
    _manualFatsController.clear();
  }

  void _openGoalsEditor() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MacroGoalsScreen(
          goals: MacroGoals(
            calories: widget.plan.caloriesGoal,
            protein: widget.plan.proteinGrams,
            carbs: widget.plan.carbsGrams,
            fats: widget.plan.fatsGrams,
          ),
          onSave: widget.onUpdateGoals,
        ),
      ),
    );
  }

  void _saveWeightEntry() {
    final raw = _weightController.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (value == null || value < 30 || value > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid weight (30-250).')),
      );
      return;
    }

    final now = DateTime.now();
    widget.onAddWeight(
      WeightEntry(
        date: DateTime(now.year, now.month, now.day),
        weight: value,
      ),
    );
    _weightController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Weight saved for today.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          PageFade(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Header(),
                  const SizedBox(height: 28),
                  Text(
                    _greetingText(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.plan.displayName,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _calorieStatus(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _caloriesLeft() >= 0
                          ? AppColors.muted
                          : AppColors.secondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _CaloriesCard(
                    consumed: _consumedCalories.toDouble(),
                    goal: widget.plan.caloriesGoal.toDouble(),
                    onEditGoals: _openGoalsEditor,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionCard(
                          title: 'Scan meal',
                          subtitle: 'Camera',
                          icon: Icons.camera_alt_rounded,
                          color: AppColors.surfaceSecondary,
                          isLoading: _isAnalyzingImage,
                          onTap: () => _pickImage(
                            source: ImageSource.camera,
                            subtitle: 'Photo analysis',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionCard(
                          title: 'Upload',
                          subtitle: 'Gallery',
                          icon: Icons.image_rounded,
                          color: AppColors.surfaceSecondary,
                          isLoading: _isAnalyzingImage,
                          onTap: () => _pickImage(
                            source: ImageSource.gallery,
                            subtitle: 'Photo analysis',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _MacrosRow(
                    protein: _consumedProtein ?? 0,
                    proteinGoal: widget.plan.proteinGrams,
                    carbs: _consumedCarbs ?? 0,
                    carbsGoal: widget.plan.carbsGrams,
                    fats: _consumedFats ?? 0,
                    fatsGoal: widget.plan.fatsGrams,
                  ),
                  const SizedBox(height: 24),
                  _WeightEntryCard(
                    latestWeight: widget.latestWeight,
                    controller: _weightController,
                    onSave: _saveWeightEntry,
                  ),
                  const SizedBox(height: 20),
                  _ManualEntryCard(
                    nameController: _manualNameController,
                    caloriesController: _manualCaloriesController,
                    proteinController: _manualProteinController,
                    carbsController: _manualCarbsController,
                    fatsController: _manualFatsController,
                    onSubmit: _addManualMeal,
                  ),
                ],
              ),
            ),
          ),
          if (_isAnalyzingImage)
            Positioned.fill(
              child: AbsorbPointer(
                child: Container(
                  color: Colors.black.withOpacity(0.16),
                  alignment: Alignment.center,
                  child: Container(
                    width: 244,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppShadows.floating,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 34,
                          height: 34,
                          child: CircularProgressIndicator(
                            strokeWidth: 3.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.secondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Analyzing meal',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _analysisSource == 'camera'
                              ? 'Reading your camera photo...'
                              : 'Reading your gallery photo...',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppShadows.card,
              ),
              child: const Icon(
                Icons.local_fire_department_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'NutriTrack',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.secondary,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: AppColors.secondary,
              ),
              SizedBox(width: 6),
              Text(
                'Today',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CaloriesCard extends StatelessWidget {
  final double consumed;
  final double goal;
  final VoidCallback onEditGoals;

  const _CaloriesCard({
    required this.consumed,
    required this.goal,
    required this.onEditGoals,
  });

  @override
  Widget build(BuildContext context) {
    final progress = goal == 0 ? 0.0 : (consumed / goal).clamp(0, 1).toDouble();
    final remaining = (goal - consumed).round();
    return MonoCard(
      padding: const EdgeInsets.all(22),
      color: const Color(0xFFFBFBFC),
      boxShadow: AppShadows.floating,
      child: Stack(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Today',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      remaining >= 0
                          ? remaining.toString()
                          : '-${remaining.abs()}',
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w800,
                        fontSize: 48,
                        letterSpacing: -1.4,
                        height: 0.95,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      remaining >= 0 ? 'kcal left today' : 'kcal above target',
                      style: TextStyle(
                        color: remaining >= 0
                            ? AppColors.muted
                            : AppColors.secondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${(progress * 100).round()}% of daily goal',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${consumed.toInt()} consumed of ${goal.toInt()}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              _ProgressRing(
                size: 114,
                progress: progress,
                icon: Icons.local_fire_department_rounded,
                color: AppColors.secondary,
              ),
            ],
          ),
          Positioned(
            top: 0,
            right: 0,
            child: InkWell(
              onTap: onEditGoals,
              borderRadius: BorderRadius.circular(AppRadii.medium),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.medium),
                  border: Border.all(color: AppColors.divider),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double size;
  final double progress;
  final IconData icon;
  final Color color;

  const _ProgressRing({
    required this.size,
    required this.progress,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceSecondary,
              border: Border.all(color: AppColors.divider.withOpacity(0.85)),
            ),
          ),
          SizedBox(
            width: size - 10,
            height: size - 10,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 11,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          Container(
            width: size - 40,
            height: size - 40,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(height: 4),
                Text(
                  '${(progress * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MacrosRow extends StatelessWidget {
  final int protein;
  final int proteinGoal;
  final int carbs;
  final int carbsGoal;
  final int fats;
  final int fatsGoal;

  const _MacrosRow({
    required this.protein,
    required this.proteinGoal,
    required this.carbs,
    required this.carbsGoal,
    required this.fats,
    required this.fatsGoal,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MacroCard(
            label: 'Protein',
            amount: '$protein g',
            subtitle: '$protein g / $proteinGoal g',
            progress: proteinGoal == 0 ? 0 : protein / proteinGoal,
            icon: Icons.restaurant_rounded,
            color: AppColors.macroProtein,
            background: AppColors.macroProteinSoft,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MacroCard(
            label: 'Carbs',
            amount: '$carbs g',
            subtitle: '$carbs g / $carbsGoal g',
            progress: carbsGoal == 0 ? 0 : carbs / carbsGoal,
            icon: Icons.ramen_dining_rounded,
            color: AppColors.macroCarbs,
            background: AppColors.macroCarbsSoft,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MacroCard(
            label: 'Fats',
            amount: '$fats g',
            subtitle: '$fats g / $fatsGoal g',
            progress: fatsGoal == 0 ? 0 : fats / fatsGoal,
            icon: Icons.water_drop_rounded,
            color: AppColors.macroFats,
            background: AppColors.macroFatsSoft,
          ),
        ),
      ],
    );
  }
}

class _MacroCard extends StatelessWidget {
  final String label;
  final String amount;
  final String subtitle;
  final double progress;
  final IconData icon;
  final Color color;
  final Color background;

  const _MacroCard({
    required this.label,
    required this.amount,
    required this.subtitle,
    required this.progress,
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      color: AppColors.surface,
      expand: false,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CircleIcon(
            icon: icon,
            color: color,
            background: background,
          ),
          const SizedBox(height: 14),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: amount,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 4,
              value: progress.clamp(0, 1).toDouble(),
              backgroundColor: AppColors.surfaceSecondary,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightEntryCard extends StatelessWidget {
  final WeightEntry? latestWeight;
  final TextEditingController controller;
  final VoidCallback onSave;

  const _WeightEntryCard({
    required this.latestWeight,
    required this.controller,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final latestLabel = latestWeight == null
        ? 'No weight logged yet'
        : '${latestWeight!.weight.toStringAsFixed(1)} kg';

    return MonoCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Today's weight",
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Track your body trend over time',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _formatShortDate(today),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.accentMintSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.monitor_weight_outlined,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      latestLabel,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Latest saved entry',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              hintText: 'Enter weight (kg)',
              prefixIcon: Icon(
                Icons.edit_rounded,
                size: 18,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: onSave,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Save entry'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isLoading;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: MonoCard(
        color: color,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CircleIcon(
                  icon: icon,
                  color: AppColors.secondary,
                  background: Colors.white,
                ),
                Icon(
                  isLoading
                      ? Icons.more_horiz_rounded
                      : Icons.arrow_outward_rounded,
                  color: AppColors.muted,
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.secondary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isLoading ? 'Analyzing...' : subtitle,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualEntryCard extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController caloriesController;
  final TextEditingController proteinController;
  final TextEditingController carbsController;
  final TextEditingController fatsController;
  final VoidCallback onSubmit;

  const _ManualEntryCard({
    required this.nameController,
    required this.caloriesController,
    required this.proteinController,
    required this.carbsController,
    required this.fatsController,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              _CircleIcon(
                icon: Icons.add_chart_rounded,
                color: AppColors.accentBlue,
                background: AppColors.accentBlueSoft,
              ),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add meal manually',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Quick entry for calories and macros',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InputRow(
            controller: nameController,
            hint: 'Meal name (e.g., Chicken breast)',
            icon: Icons.edit_rounded,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _InputRow(
                  controller: caloriesController,
                  hint: 'Calories',
                  icon: Icons.local_fire_department_rounded,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InputRow(
                  controller: proteinController,
                  hint: 'Protein',
                  icon: Icons.restaurant_rounded,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _InputRow(
                  controller: carbsController,
                  hint: 'Carbs',
                  icon: Icons.ramen_dining_rounded,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InputRow(
                  controller: fatsController,
                  hint: 'Fats',
                  icon: Icons.water_drop_rounded,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                minimumSize: const Size.fromHeight(48),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: onSubmit,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Add meal'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InputRow extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;

  const _InputRow({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.surface,
        prefixIcon: Icon(icon, size: 18, color: AppColors.muted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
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

String _mealTypeForTime(DateTime time) {
  final hour = time.hour;
  if (hour < 11) {
    return 'Breakfast';
  }
  if (hour < 16) {
    return 'Lunch';
  }
  if (hour < 22) {
    return 'Dinner';
  }
  return 'Snack';
}

class _CircleIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;

  const _CircleIcon({
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
