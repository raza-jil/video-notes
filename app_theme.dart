import 'package:flutter/material.dart';

class AppColors {
  static const teal = Color(0xFF0B6B63);
  static const tealLight = Color(0xFF0E8F83);
  static const tealSoft = Color(0xFFD5EAE6);
  static const bg = Color(0xFFEEF3F1);
  static const card = Color(0xFFF8FBFA);
  static const line = Color(0xFFD3DDDA);
  static const ink = Color(0xFF16201E);
  static const muted = Color(0xFF65736F);
  static const amber = Color(0xFFF2B544);
  static const amberBg = Color(0xFFFFF1D6);
  static const danger = Color(0xFFB3261E);
}

const brandGradient = LinearGradient(
  colors: [AppColors.teal, AppColors.tealLight],
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.teal,
    primary: AppColors.teal,
    surface: AppColors.bg,
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: w),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.ink,
      titleTextStyle:
          TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: AppColors.ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: border(const Color(0xFF79868A)),
      enabledBorder: border(const Color(0xFF79868A)),
      focusedBorder: border(AppColors.teal, 2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 2),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFC3D0CC),
        disabledForegroundColor: const Color(0xFF7B8985),
        minimumSize: const Size(64, 52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.teal,
        minimumSize: const Size(64, 48),
        side: const BorderSide(color: Color(0xFF79868A)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFFE3ECE9),
      indicatorColor: const Color(0xFFC6E4DF),
      labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF2B3432),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
