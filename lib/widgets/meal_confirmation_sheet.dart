import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/meal_draft.dart';
import '../models/meal_type.dart';
import '../theme/app_theme.dart';
import '../widgets/meal_type_picker.dart';
import '../widgets/mono_card.dart';

class MealConfirmationSheet extends StatefulWidget {
  final MealDraft initialDraft;
  final String title;
  final String description;

  const MealConfirmationSheet({
    super.key,
    required this.initialDraft,
    required this.title,
    required this.description,
  });

  static Future<MealDraft?> show(
    BuildContext context, {
    required MealDraft initialDraft,
    required String title,
    required String description,
  }) {
    return showModalBottomSheet<MealDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MealConfirmationSheet(
        initialDraft: initialDraft,
        title: title,
        description: description,
      ),
    );
  }

  @override
  State<MealConfirmationSheet> createState() => _MealConfirmationSheetState();
}

class _MealConfirmationSheetState extends State<MealConfirmationSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatsController;
  late final TextEditingController _gramsController;

  late String _mealType;
  late DateTime _dateTime;
  late int? _grams;
  late double? _caloriesPer100g;
  late double? _proteinPer100g;
  late double? _carbsPer100g;
  late double? _fatsPer100g;

  @override
  void initState() {
    super.initState();
    final draft = widget.initialDraft;
    _titleController = TextEditingController(text: draft.title);
    _caloriesController = TextEditingController(
      text: _fieldValue(draft.calories),
    );
    _proteinController =
        TextEditingController(text: _fieldValue(draft.protein));
    _carbsController = TextEditingController(text: _fieldValue(draft.carbs));
    _fatsController = TextEditingController(text: _fieldValue(draft.fats));
    _mealType = normalizeMealType(draft.mealType);
    _dateTime = draft.dateTime;
    _grams = _showsPortionEditor ? (draft.grams ?? 100) : draft.grams;
    _gramsController = TextEditingController(text: _fieldValue(_grams));
    _caloriesPer100g = _derivePer100(draft.calories, _grams);
    _proteinPer100g = _derivePer100(draft.protein, _grams);
    _carbsPer100g = _derivePer100(draft.carbs, _grams);
    _fatsPer100g = _derivePer100(draft.fats, _grams);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatsController.dispose();
    _gramsController.dispose();
    super.dispose();
  }

  bool get _showsPortionEditor {
    final image = widget.initialDraft.imageBase64?.trim();
    return (image != null && image.isNotEmpty) ||
        widget.initialDraft.grams != null;
  }

  String _fieldValue(int? value) {
    if (value == null || value == 0) {
      return '';
    }
    return '$value';
  }

  double? _derivePer100(int? total, int? grams) {
    if (total == null) {
      return null;
    }
    final safeGrams = grams != null && grams > 0 ? grams : 100;
    return (total / safeGrams) * 100;
  }

  int? _parseController(TextEditingController controller) {
    return int.tryParse(controller.text.trim());
  }

  int _scaleFromPer100(double? per100, int grams) {
    if (per100 == null) {
      return 0;
    }
    return ((per100 * grams) / 100).round();
  }

  void _syncBaseFromCurrentFields() {
    final grams = _grams != null && _grams! > 0 ? _grams! : 100;
    _caloriesPer100g =
        _derivePer100(_parseController(_caloriesController), grams);
    _proteinPer100g =
        _derivePer100(_parseController(_proteinController), grams);
    _carbsPer100g = _derivePer100(_parseController(_carbsController), grams);
    _fatsPer100g = _derivePer100(_parseController(_fatsController), grams);
  }

  void _applyPortion(int grams) {
    if (!_showsPortionEditor) {
      return;
    }
    final safeGrams = grams.clamp(10, 500).toInt();
    setState(() {
      _grams = safeGrams;
      _gramsController.value = TextEditingValue(
        text: '$safeGrams',
        selection: TextSelection.collapsed(offset: '$safeGrams'.length),
      );
      if (_caloriesPer100g != null) {
        _caloriesController.text =
            '${_scaleFromPer100(_caloriesPer100g, safeGrams)}';
      }
      if (_proteinPer100g != null) {
        _proteinController.text =
            '${_scaleFromPer100(_proteinPer100g, safeGrams)}';
      }
      if (_carbsPer100g != null) {
        _carbsController.text = '${_scaleFromPer100(_carbsPer100g, safeGrams)}';
      }
      if (_fatsPer100g != null) {
        _fatsController.text = '${_scaleFromPer100(_fatsPer100g, safeGrams)}';
      }
    });
  }

  void _submitPortion(String raw) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) {
      _gramsController.text = _fieldValue(_grams);
      return;
    }
    _applyPortion(parsed);
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (selected == null) {
      return;
    }

    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  void _submit() {
    final title = _titleController.text.trim();
    final calories = int.tryParse(_caloriesController.text.trim());
    final protein = int.tryParse(_proteinController.text.trim());
    final carbs = int.tryParse(_carbsController.text.trim());
    final fats = int.tryParse(_fatsController.text.trim());

    if (title.isEmpty ||
        calories == null ||
        protein == null ||
        carbs == null ||
        fats == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete the title and all nutrition fields.'),
        ),
      );
      return;
    }

    if (calories < 0 || protein < 0 || carbs < 0 || fats < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nutrition values must be zero or greater.'),
        ),
      );
      return;
    }

    Navigator.of(context).pop(
      widget.initialDraft.copyWith(
        title: title,
        mealType: normalizeMealType(_mealType),
        dateTime: _dateTime,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fats: fats,
        grams: _grams,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageBytes = widget.initialDraft.imageBase64 == null ||
            widget.initialDraft.imageBase64!.isEmpty
        ? null
        : base64Decode(widget.initialDraft.imageBase64!);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
                const SizedBox(height: 18),
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.description,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
                if (imageBytes != null) ...[
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.memory(
                      imageBytes,
                      width: double.infinity,
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                if (widget.initialDraft.detectedItems.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.initialDraft.detectedItems
                        .take(6)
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
                                color: AppColors.secondary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 22),
                const _SheetLabel('Meal type'),
                const SizedBox(height: 10),
                MealTypePicker(
                  selectedType: _mealType,
                  onChanged: (value) =>
                      setState(() => _mealType = normalizeMealType(value)),
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(
                      child: _InfoCard(
                        label: 'Time',
                        value: _formatTime(_dateTime),
                        icon: Icons.schedule_rounded,
                        onTap: _pickTime,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoCard(
                        label: 'Meal type',
                        value: normalizeMealType(_mealType),
                        icon: Icons.restaurant_menu_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (_showsPortionEditor) ...[
                  MonoCard(
                    color: AppColors.surfaceSecondary,
                    boxShadow: const <BoxShadow>[],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Portion size',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Adjust grams here before saving. Calories and macros update automatically.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _gramsController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Portion (g)',
                                  prefixIcon: Icon(Icons.scale_rounded),
                                ),
                                onSubmitted: _submitPortion,
                                onEditingComplete: () =>
                                    _submitPortion(_gramsController.text),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                _grams == null ? '--' : '${_grams} g',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: AppColors.accentBlue,
                            inactiveTrackColor: AppColors.divider,
                            thumbColor: AppColors.accentBlue,
                            overlayColor:
                                AppColors.accentBlue.withOpacity(0.12),
                          ),
                          child: Slider(
                            min: 10,
                            max: 500,
                            divisions: 49,
                            value: (_grams ?? 100).clamp(10, 500).toDouble(),
                            onChanged: (value) => _applyPortion(value.round()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                const _SheetLabel('Meal details'),
                const SizedBox(height: 10),
                TextField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Meal title',
                    prefixIcon: Icon(Icons.edit_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _caloriesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Calories',
                          prefixIcon: Icon(Icons.local_fire_department_rounded),
                        ),
                        onChanged: (_) => _syncBaseFromCurrentFields(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _proteinController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Protein',
                          prefixIcon: Icon(Icons.restaurant_rounded),
                        ),
                        onChanged: (_) => _syncBaseFromCurrentFields(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _carbsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Carbs',
                          prefixIcon: Icon(Icons.ramen_dining_rounded),
                        ),
                        onChanged: (_) => _syncBaseFromCurrentFields(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _fatsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Fats',
                          prefixIcon: Icon(Icons.water_drop_rounded),
                        ),
                        onChanged: (_) => _syncBaseFromCurrentFields(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Save meal'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  final String text;

  const _SheetLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppColors.secondary,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  const _InfoCard({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = MonoCard(
      color: AppColors.surfaceSecondary,
      boxShadow: const <BoxShadow>[],
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.secondary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.muted,
            ),
        ],
      ),
    );

    if (onTap == null) {
      return child;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.large),
      onTap: onTap,
      child: child,
    );
  }
}

String _formatTime(DateTime dateTime) {
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
