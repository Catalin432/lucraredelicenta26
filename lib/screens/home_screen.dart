import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/analyzed_meal.dart';
import '../models/meal_draft.dart';
import '../models/meal_type.dart';
import '../models/nutrition_plan.dart';
import '../models/user_entries.dart';
import '../theme/app_theme.dart';
import '../widgets/meal_confirmation_sheet.dart';
import '../widgets/mono_card.dart';
import '../widgets/page_fade.dart';
import 'macro_goals_screen.dart';

class HomeScreen extends StatefulWidget {
  final NutritionPlan plan;
  final WeightEntry? latestWeight;
  final DailyNutritionEntry todayEntry;
  final ValueChanged<MacroGoals> onUpdateGoals;
  final ValueChanged<WeightEntry> onAddWeight;
  final ValueChanged<NutritionDelta> onAddNutrition;
  final ValueChanged<MealEntry> onAddMeal;
  final VoidCallback onOpenJournal;
  final VoidCallback onOpenProgress;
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
    required this.onOpenJournal,
    required this.onOpenProgress,
    required this.onAnalyzeMealImage,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();

  bool _isAnalyzingImage = false;
  String _analysisSource = '';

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

  int _caloriesLeft() => widget.plan.caloriesGoal - widget.todayEntry.calories;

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

  Future<void> _pickImage({
    required ImageSource source,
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

    MealDraft? draft;
    try {
      final imageBytes = await image.readAsBytes();
      final analyzedMeal = await widget.onAnalyzeMealImage(
        imageBytes: imageBytes,
        fileName: image.name,
      );
      draft = MealDraft(
        dateTime: DateTime.now(),
        title: _normalizedAnalyzedTitle(analyzedMeal),
        subtitle: 'Photo analysis',
        mealType: mealTypeForTime(DateTime.now()),
        calories: analyzedMeal.calories,
        protein: analyzedMeal.protein,
        carbs: analyzedMeal.carbs,
        fats: analyzedMeal.fats,
        imageBase64: base64Encode(imageBytes),
        grams: analyzedMeal.grams,
        detectedItems: analyzedMeal.detectedItems,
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

    if (!mounted || draft == null) {
      return;
    }

    await _openMealConfirmation(
      draft: draft,
      title: 'Confirm meal',
      description:
          'Review the analysis, choose the meal type, and adjust any details before saving.',
    );
  }

  Future<void> _openManualMeal() async {
    final now = DateTime.now();
    await _openMealConfirmation(
      draft: MealDraft(
        dateTime: now,
        title: '',
        subtitle: 'Added manually',
        mealType: mealTypeForTime(now),
      ),
      title: 'Add meal manually',
      description:
          'Enter the meal details, choose when it belongs, and save it to your journal.',
    );
  }

  Future<void> _openMealConfirmation({
    required MealDraft draft,
    required String title,
    required String description,
  }) async {
    final confirmed = await MealConfirmationSheet.show(
      context,
      initialDraft: draft,
      title: title,
      description: description,
    );

    if (!mounted || confirmed == null) {
      return;
    }

    _saveMeal(confirmed);
  }

  void _saveMeal(MealDraft draft) {
    final calories = draft.calories;
    final protein = draft.protein;
    final carbs = draft.carbs;
    final fats = draft.fats;
    if (calories == null || protein == null || carbs == null || fats == null) {
      return;
    }

    final grams = draft.grams != null && draft.grams! > 0 ? draft.grams! : 100;
    final mealType = normalizeMealType(draft.mealType);
    widget.onAddMeal(
      MealEntry(
        dateTime: draft.dateTime,
        title: draft.title.trim(),
        subtitle: draft.subtitle,
        mealType: mealType,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fats: fats,
        imageBase64: draft.imageBase64,
        grams: grams,
        detectedItems: draft.detectedItems,
        baseCaloriesPer100g: (calories / grams) * 100,
        baseProteinPer100g: (protein / grams) * 100,
        baseCarbsPer100g: (carbs / grams) * 100,
        baseFatsPer100g: (fats / grams) * 100,
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${draft.title.trim().isEmpty ? 'Meal' : draft.title.trim()} saved to $mealType.',
        ),
        action: SnackBarAction(
          label: 'Journal',
          onPressed: widget.onOpenJournal,
        ),
      ),
    );
  }

  Future<void> _openWeightLogger() async {
    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WeightLogSheet(
        initialValue: widget.latestWeight?.weight,
      ),
    );
    if (!mounted || result == null) {
      return;
    }

    final now = DateTime.now();
    widget.onAddWeight(
      WeightEntry(
        date: DateTime(now.year, now.month, now.day),
        weight: result,
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Weight saved for today.'),
        action: SnackBarAction(
          label: 'Progress',
          onPressed: widget.onOpenProgress,
        ),
      ),
    );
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
    const banned = <String>[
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
                  _TopBar(
                    dateLabel: _formatHeaderDate(DateTime.now()),
                  ),
                  const SizedBox(height: 20),
                  _GreetingHero(
                    greeting: _greetingText(),
                    name: widget.plan.displayName,
                  ),
                  const SizedBox(height: 22),
                  _CaloriesSummaryCard(
                    consumed: widget.todayEntry.calories.toDouble(),
                    goal: widget.plan.caloriesGoal.toDouble(),
                    status: _calorieStatus(),
                    onEditGoals: _openGoalsEditor,
                  ),
                  const SizedBox(height: 24),
                  const _SectionHeader(
                    title: 'Add meal',
                    subtitle:
                        'Choose how you want to log food, then confirm the details before saving.',
                  ),
                  const SizedBox(height: 12),
                  _AddMealSection(
                    isBusy: _isAnalyzingImage,
                    onScanMeal: () => _pickImage(source: ImageSource.camera),
                    onUploadPhoto: () =>
                        _pickImage(source: ImageSource.gallery),
                    onManualEntry: _openManualMeal,
                  ),
                  const SizedBox(height: 24),
                  const _SectionHeader(
                    title: 'Macro overview',
                    subtitle: 'A quick read on protein, carbs, and fats today.',
                  ),
                  const SizedBox(height: 12),
                  _MacrosOverview(
                    protein: widget.todayEntry.protein,
                    proteinGoal: widget.plan.proteinGrams,
                    carbs: widget.todayEntry.carbs,
                    carbsGoal: widget.plan.carbsGrams,
                    fats: widget.todayEntry.fats,
                    fatsGoal: widget.plan.fatsGrams,
                  ),
                  const SizedBox(height: 24),
                  _WeightSummaryCard(
                    latestWeight: widget.latestWeight,
                    onLogWeight: _openWeightLogger,
                    onOpenProgress: widget.onOpenProgress,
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

class _TopBar extends StatelessWidget {
  final String dateLabel;

  const _TopBar({
    required this.dateLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.divider),
            boxShadow: const [
              BoxShadow(
                color: Color(0x120F172A),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF101828), Color(0xFF344054)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'NutriTrack',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Nutrition made simple',
                    style: TextStyle(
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.divider),
            boxShadow: const [
              BoxShadow(
                color: Color(0x120F172A),
                blurRadius: 18,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: AppColors.secondary,
              ),
              const SizedBox(width: 6),
              Text(
                dateLabel,
                style: const TextStyle(
                  fontSize: 12,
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

class _GreetingHero extends StatelessWidget {
  final String greeting;
  final String name;

  const _GreetingHero({
    required this.greeting,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.accentBlueSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              greeting,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.secondary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            name,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: AppColors.secondary,
              letterSpacing: -0.8,
              height: 0.98,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Track meals quickly, stay close to your goals, and keep the day moving.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.secondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _CaloriesSummaryCard extends StatelessWidget {
  final double consumed;
  final double goal;
  final String status;
  final VoidCallback onEditGoals;

  const _CaloriesSummaryCard({
    required this.consumed,
    required this.goal,
    required this.status,
    required this.onEditGoals,
  });

  @override
  Widget build(BuildContext context) {
    final progress = goal == 0 ? 0.0 : (consumed / goal).clamp(0, 1).toDouble();
    final remaining = (goal - consumed).round();
    final over = remaining < 0;

    return MonoCard(
      padding: const EdgeInsets.all(22),
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF7FAFC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x140F172A),
          blurRadius: 28,
          offset: Offset(0, 12),
        ),
      ],
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                        'Daily summary',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      over ? '-${remaining.abs()}' : '$remaining',
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: AppColors.secondary,
                        letterSpacing: -1.4,
                        height: 0.95,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'kcal remaining',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color:
                            over ? AppColors.accentRose : AppColors.accentMint,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                children: [
                  _ProgressRing(
                    size: 126,
                    progress: progress,
                    icon: Icons.local_fire_department_rounded,
                    color: over ? AppColors.accentRose : AppColors.secondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${consumed.round()} of ${goal.round()} kcal',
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
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _SummaryStat(
                  label: 'Consumed',
                  value: '${consumed.round()} kcal',
                  color: AppColors.accentAmber,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryStat(
                  label: 'Target',
                  value: '${goal.round()} kcal',
                  color: AppColors.accentBlue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryStat(
                  label: 'Status',
                  value: over ? 'Over' : 'On track',
                  color: over ? AppColors.accentRose : AppColors.accentMint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onEditGoals,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Adjust goals'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryStat({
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
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: color == AppColors.accentAmber ? AppColors.primary : color,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddMealSection extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onScanMeal;
  final VoidCallback onUploadPhoto;
  final VoidCallback onManualEntry;

  const _AddMealSection({
    required this.isBusy,
    required this.onScanMeal,
    required this.onUploadPhoto,
    required this.onManualEntry,
  });

  @override
  Widget build(BuildContext context) {
    return MonoCard(
      padding: const EdgeInsets.all(16),
      gradient: const LinearGradient(
        colors: <Color>[Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        children: [
          Row(
            children: const [
              Icon(
                Icons.add_box_rounded,
                size: 18,
                color: AppColors.secondary,
              ),
              SizedBox(width: 8),
              Text(
                'Quick meal logging',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _MealActionTile(
            title: 'Scan meal',
            subtitle: isBusy ? 'Analyzing your latest image...' : 'Use camera',
            icon: Icons.camera_alt_rounded,
            accent: AppColors.accentMint,
            onTap: isBusy ? null : onScanMeal,
          ),
          const SizedBox(height: 12),
          _MealActionTile(
            title: 'Upload photo',
            subtitle:
                isBusy ? 'Please wait for the current scan.' : 'From gallery',
            icon: Icons.image_rounded,
            accent: AppColors.accentAmber,
            onTap: isBusy ? null : onUploadPhoto,
          ),
          const SizedBox(height: 12),
          _MealActionTile(
            title: 'Add manually',
            subtitle: 'Type meal details yourself',
            icon: Icons.edit_note_rounded,
            accent: AppColors.accentBlue,
            onTap: isBusy ? null : onManualEntry,
          ),
        ],
      ),
    );
  }
}

class _MealActionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;

  const _MealActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.large),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: onTap == null ? const Color(0xFFF8FAFC) : Colors.white,
          borderRadius: BorderRadius.circular(AppRadii.large),
          border: Border.all(color: accent.withOpacity(0.2)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12101828),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    accent.withOpacity(0.24),
                    accent.withOpacity(0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: accent.withOpacity(0.24)),
              ),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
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
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: onTap == null
                    ? AppColors.surfaceSecondary
                    : accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                onTap == null
                    ? Icons.more_horiz_rounded
                    : Icons.arrow_forward_rounded,
                color: onTap == null ? AppColors.muted : accent,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacrosOverview extends StatelessWidget {
  final int protein;
  final int proteinGoal;
  final int carbs;
  final int carbsGoal;
  final int fats;
  final int fatsGoal;

  const _MacrosOverview({
    required this.protein,
    required this.proteinGoal,
    required this.carbs,
    required this.carbsGoal,
    required this.fats,
    required this.fatsGoal,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 300) {
          return Column(
            children: [
              _MacroCard(
                label: 'Protein',
                amount: '$protein g',
                subtitle: '$protein / $proteinGoal g',
                progress: proteinGoal == 0 ? 0 : protein / proteinGoal,
                icon: Icons.restaurant_rounded,
                color: AppColors.macroProtein,
                background: AppColors.macroProteinSoft,
              ),
              const SizedBox(height: 12),
              _MacroCard(
                label: 'Carbs',
                amount: '$carbs g',
                subtitle: '$carbs / $carbsGoal g',
                progress: carbsGoal == 0 ? 0 : carbs / carbsGoal,
                icon: Icons.ramen_dining_rounded,
                color: AppColors.macroCarbs,
                background: AppColors.macroCarbsSoft,
              ),
              const SizedBox(height: 12),
              _MacroCard(
                label: 'Fats',
                amount: '$fats g',
                subtitle: '$fats / $fatsGoal g',
                progress: fatsGoal == 0 ? 0 : fats / fatsGoal,
                icon: Icons.water_drop_rounded,
                color: AppColors.macroFats,
                background: AppColors.macroFatsSoft,
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child: _MacroCard(
                label: 'Protein',
                amount: '$protein g',
                subtitle: '$protein / $proteinGoal g',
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
                subtitle: '$carbs / $carbsGoal g',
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
                subtitle: '$fats / $fatsGoal g',
                progress: fatsGoal == 0 ? 0 : fats / fatsGoal,
                icon: Icons.water_drop_rounded,
                color: AppColors.macroFats,
                background: AppColors.macroFatsSoft,
              ),
            ),
          ],
        );
      },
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
      expand: false,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF9FBFD)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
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
          Text(
            amount,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppColors.secondary,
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
              minHeight: 6,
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

class _WeightSummaryCard extends StatelessWidget {
  final WeightEntry? latestWeight;
  final VoidCallback onLogWeight;
  final VoidCallback onOpenProgress;

  const _WeightSummaryCard({
    required this.latestWeight,
    required this.onLogWeight,
    required this.onOpenProgress,
  });

  @override
  Widget build(BuildContext context) {
    final weightLabel = latestWeight == null
        ? 'No weight saved'
        : '${latestWeight!.weight.toStringAsFixed(1)} kg';
    final caption = latestWeight == null
        ? 'Track weight in Progress when you need it.'
        : 'Last updated ${_formatShortDate(latestWeight!.date)}';

    return MonoCard(
      padding: const EdgeInsets.all(18),
      gradient: const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Weight summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Keep this lightweight on Home and dive deeper in Progress.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.accentMintSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.monitor_weight_outlined,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      weightLabel,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      caption,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onLogWeight,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Log weight'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onOpenProgress,
                  icon: const Icon(Icons.show_chart_rounded, size: 18),
                  label: const Text('View progress'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeightLogSheet extends StatefulWidget {
  final double? initialValue;

  const _WeightLogSheet({
    required this.initialValue,
  });

  @override
  State<_WeightLogSheet> createState() => _WeightLogSheetState();
}

class _WeightLogSheetState extends State<_WeightLogSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue == null
          ? ''
          : widget.initialValue!.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (value == null || value < 30 || value > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid weight (30-250).')),
      );
      return;
    }

    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 14,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 18),
              const Text(
                'Log today\'s weight',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Save a quick entry without turning Home into a large form.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Weight (kg)',
                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Save weight'),
                ),
              ),
            ],
          ),
        ),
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

String _formatHeaderDate(DateTime date) {
  const weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  return '${weekdays[date.weekday - 1]}, ${_formatShortDate(date)}';
}

String _formatShortDate(DateTime date) {
  const months = <String>[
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
