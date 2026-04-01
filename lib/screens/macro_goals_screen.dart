import 'package:flutter/material.dart';
import '../models/user_entries.dart';
import '../theme/app_theme.dart';
import '../widgets/mono_card.dart';

class MacroGoalsScreen extends StatefulWidget {
  final MacroGoals goals;
  final ValueChanged<MacroGoals> onSave;

  const MacroGoalsScreen({
    super.key,
    required this.goals,
    required this.onSave,
  });

  @override
  State<MacroGoalsScreen> createState() => _MacroGoalsScreenState();
}

class _MacroGoalsScreenState extends State<MacroGoalsScreen> {
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatsController;

  @override
  void initState() {
    super.initState();
    _caloriesController =
        TextEditingController(text: widget.goals.calories.toString());
    _proteinController =
        TextEditingController(text: widget.goals.protein.toString());
    _carbsController =
        TextEditingController(text: widget.goals.carbs.toString());
    _fatsController =
        TextEditingController(text: widget.goals.fats.toString());
  }

  @override
  void dispose() {
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatsController.dispose();
    super.dispose();
  }

  void _saveGoals() {
    final calories = int.tryParse(_caloriesController.text.trim());
    final protein = int.tryParse(_proteinController.text.trim());
    final carbs = int.tryParse(_carbsController.text.trim());
    final fats = int.tryParse(_fatsController.text.trim());

    if (calories == null || protein == null || carbs == null || fats == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill in all values.')),
      );
      return;
    }
    if (calories < 800 || calories > 5000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Calories must be 800-5000.')),
      );
      return;
    }
    if (protein < 0 || protein > 400 || carbs < 0 || carbs > 500 || fats < 0 || fats > 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Macro values must be reasonable.')),
      );
      return;
    }

    widget.onSave(
      MacroGoals(
        calories: calories,
        protein: protein,
        carbs: carbs,
        fats: fats,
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
          'Adjust goals',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set daily targets',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Update calories and macros quickly.',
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
                  _GoalField(
                    label: 'Calories',
                    suffix: 'kcal',
                    icon: Icons.local_fire_department_rounded,
                    controller: _caloriesController,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _GoalField(
                          label: 'Protein',
                          suffix: 'g',
                          icon: Icons.restaurant_rounded,
                          controller: _proteinController,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _GoalField(
                          label: 'Carbs',
                          suffix: 'g',
                          icon: Icons.ramen_dining_rounded,
                          controller: _carbsController,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _GoalField(
                    label: 'Fats',
                    suffix: 'g',
                    icon: Icons.water_drop_rounded,
                    controller: _fatsController,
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
                onPressed: _saveGoals,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalField extends StatelessWidget {
  final String label;
  final String suffix;
  final IconData icon;
  final TextEditingController controller;

  const _GoalField({
    required this.label,
    required this.suffix,
    required this.icon,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        suffixText: suffix,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
