import 'package:flutter/material.dart';

import '../models/meal_type.dart';
import '../theme/app_theme.dart';

class MealTypePicker extends StatelessWidget {
  final String selectedType;
  final ValueChanged<String> onChanged;

  const MealTypePicker({
    super.key,
    required this.selectedType,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: mealTypes.map((type) {
        final isSelected = selectedType == type;
        return ChoiceChip(
          label: Text(type),
          selected: isSelected,
          onSelected: (_) => onChanged(type),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          labelStyle: TextStyle(
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : AppColors.secondary,
          ),
          selectedColor: AppColors.secondary,
          backgroundColor: AppColors.surfaceSecondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isSelected ? AppColors.secondary : AppColors.divider,
            ),
          ),
          showCheckmark: false,
        );
      }).toList(),
    );
  }
}
