import 'package:flutter/material.dart';

/// ألوان مستخلصة من الشعار.
class AppColors {
  static const navy = Color(0xFF24384C);
  static const yellow = Color(0xFFFFC400);
  static const orange = Color(0xFFFFA000);
  static const surface = Color(0xFFF7F9FB);
}

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.navy).copyWith(
        primary: AppColors.navy,
        onPrimary: Colors.white,
        secondary: AppColors.orange,
        onSecondary: AppColors.navy,
      ),
      scaffoldBackgroundColor: AppColors.surface,
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );
