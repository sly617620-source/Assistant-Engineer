import 'package:flutter/material.dart';

// ألوان مستخرجة تقريبيًا من الشعار: أزرق داكن وأصفر وبرتقالي.
const Color kNavy = Color(0xFF1B2A41);
const Color kAmber = Color(0xFFF5B301);
const Color kOrange = Color(0xFFF08A24);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kNavy,
    primary: kNavy,
    secondary: kAmber,
    surface: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF6F7FA),
    appBarTheme: const AppBarTheme(
      backgroundColor: kNavy,
      foregroundColor: Colors.white,
      centerTitle: true,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
