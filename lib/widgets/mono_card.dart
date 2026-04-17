import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MonoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final bool expand;
  final Gradient? gradient;
  final List<BoxShadow>? boxShadow;

  const MonoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.expand = true,
    this.gradient,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: expand ? double.infinity : null,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? AppColors.surface) : color,
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppRadii.large),
        border: Border.all(color: AppColors.divider),
        boxShadow: boxShadow ?? AppShadows.card,
      ),
      child: child,
    );
  }
}
