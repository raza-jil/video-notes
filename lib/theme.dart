import 'package:flutter/material.dart';

class AppColors {
  static const brand = Color(0xFF0B6B66);
  static const brand2 = Color(0xFF0F8F84);
  static const bg = Color(0xFFEEF3F2);
  static const ink = Color(0xFF0F2422);
  static const muted = Color(0xFF5F7471);
  static const soft = Color(0xFFE3F1EF);
  static const line = Color(0xFFDBE5E3);
}

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.brand),
      scaffoldBackgroundColor: AppColors.bg,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brand,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
