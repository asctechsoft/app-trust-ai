import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.inputBorder));
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary, primary: AppColors.primary, surface: AppColors.background),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontSize: 15, height: 1.45, color: AppColors.ink),
        bodyLarge: TextStyle(fontSize: 15, color: AppColors.ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white, isDense: true,
        contentPadding: const EdgeInsets.all(14), border: border, enabledBorder: border,
      ),
      snackBarTheme: const SnackBarThemeData(backgroundColor: AppColors.toast, behavior: SnackBarBehavior.floating),
    );
  }
}
