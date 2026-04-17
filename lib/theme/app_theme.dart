import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const background = Color(0xFFF6F7F9);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSecondary = Color(0xFFF2F3F5);
  static const primary = Color(0xFF111827);
  static const secondary = Color(0xFF0F172A);
  static const navySoft = Color(0xFF1E293B);
  static const muted = Color(0xFF667085);
  static const mutedSoft = Color(0xFF98A2B3);
  static const divider = Color(0xFFE7EBF3);
  static const accentBlue = Color(0xFF111827);
  static const accentBluePressed = Color(0xFF1F2937);
  static const accentBlueSoft = Color(0xFFEFF1F4);
  static const accentMint = Color(0xFF1F8F5F);
  static const accentMintSoft = Color(0xFFE9F7F0);
  static const accentAmber = Color(0xFFB98A37);
  static const accentAmberSoft = Color(0xFFFAF5EB);
  static const accentRose = Color(0xFFD04F5F);
  static const accentRoseSoft = Color(0xFFFDECEE);
  static const accentLavender = Color(0xFF6D5EF6);
  static const accentLavenderSoft = Color(0xFFF1EEFF);
  static const accentBlueMacroSoft = Color(0xFFF1F3F7);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);

  static const macroProtein = Color(0xFFFF4D6D);
  static const macroProteinSoft = Color(0xFFFFE4EA);
  static const macroCarbs = Color(0xFFF59E0B);
  static const macroCarbsSoft = Color(0xFFFFF4D6);
  static const macroFats = Color(0xFF3B82F6);
  static const macroFatsSoft = Color(0xFFE6F0FF);
}

class AppRadii {
  static const small = 12.0;
  static const medium = 16.0;
  static const large = 20.0;
  static const xLarge = 24.0;
}

class AppShadows {
  static final card = [
    BoxShadow(
      color: const Color(0xFF101828).withOpacity(0.06),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  static final floating = [
    BoxShadow(
      color: const Color(0xFF101828).withOpacity(0.1),
      blurRadius: 30,
      offset: const Offset(0, 12),
    ),
  ];
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: AppColors.surface,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onBackground: AppColors.primary,
      onSurface: AppColors.primary,
    ),
  );

  return base.copyWith(
    textTheme: GoogleFonts.manropeTextTheme(base.textTheme).apply(
      bodyColor: AppColors.primary,
      displayColor: AppColors.primary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.primary,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFFBFCFE),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.secondary, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      labelStyle: const TextStyle(
        color: AppColors.secondary,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: const TextStyle(
        color: AppColors.mutedSoft,
        fontWeight: FontWeight.w600,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accentBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(54),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.divider),
        backgroundColor: AppColors.surface,
        minimumSize: const Size.fromHeight(54),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.secondary,
        textStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    ),
    dividerColor: AppColors.divider,
    cardColor: AppColors.surface,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.secondary,
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
      ),
    ),
  );
}
