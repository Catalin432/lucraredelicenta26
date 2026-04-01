import 'package:flutter/material.dart';
import '../models/nutrition_plan.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';

class GoalSettingsScreen extends StatefulWidget {
  final NutritionPlan plan;
  final ValueChanged<NutritionPlan> onSave;

  const GoalSettingsScreen({
    super.key,
    required this.plan,
    required this.onSave,
  });

  @override
  State<GoalSettingsScreen> createState() => _GoalSettingsScreenState();
}

class _GoalSettingsScreenState extends State<GoalSettingsScreen> {
  late String _goal;
  late double _activityLevel;
  late final TextEditingController _targetWeightController;

  @override
  void initState() {
    super.initState();
    _goal = widget.plan.goal;
    _activityLevel = widget.plan.activityLevel;
    _targetWeightController =
        TextEditingController(text: widget.plan.targetWeightKg.toString());
  }

  @override
  void dispose() {
    _targetWeightController.dispose();
    super.dispose();
  }

  void _save() {
    final target = int.tryParse(_targetWeightController.text.trim());
    if (target == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid target.')),
      );
      return;
    }
    if (target < 30 || target > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Target must be between 30 and 250.')),
      );
      return;
    }

    widget.onSave(
      widget.plan.copyWith(
        goal: _goal,
        targetWeightKg: target,
        activityLevel: _activityLevel,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Goal settings',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Update your goal',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Target, activity, and plan direction.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            MonoCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _goal,
                    decoration: InputDecoration(
                      labelText: 'Goal',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                    ),
                    items: _goalOptions
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.value,
                            child: Text(item.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _goal = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _targetWeightController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Target (kg)',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<double>(
                    value: _activityLevel,
                    decoration: InputDecoration(
                      labelText: 'Activity level',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.divider),
                      ),
                    ),
                    items: _activityOptions
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.value,
                            child: Text(item.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _activityLevel = value);
                      }
                    },
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  elevation: 0,
                ),
                onPressed: _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option<T> {
  final T value;
  final String label;

  const _Option(this.value, this.label);
}

const _goalOptions = [
  _Option('lose', 'Lose weight'),
  _Option('maintain', 'Maintain'),
  _Option('gain', 'Build muscle'),
];

const _activityOptions = [
  _Option(1.2, 'Sedentary (1.20x)'),
  _Option(1.375, 'Lightly active (1.38x)'),
  _Option(1.55, 'Moderately active (1.55x)'),
  _Option(1.725, 'Very active (1.73x)'),
];
