import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const bgTop = Color(0xFF0A1020);
  static const bgBottom = Color(0xFF0B1A3C);
  static const card = Color(0xFF101A33);
  static const cardBorder = Color(0xFF1E2D55);
  static const navBg = Color(0xFF081330);

  static const cyan = Color(0xFF00C2FF);
  static const blue = Color(0xFF1E88FF);
  static const green = Color(0xFF00E676);
  static const red = Color(0xFFFF4D4F);
  static const orange = Color(0xFFFFA726);
  static const info = Color(0xFF29B6F6);
  static const lightBlue = Color(0xFF29B6F6);
  static const purple = Color(0xFF9C6BFF);
  static const mapDot = Color(0xFF2F6FE4);

  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFF8FA3C7);

  static const bgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgTop, bgBottom],
  );

  static const accentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [blue, cyan],
  );
}

class AppTheme {
  AppTheme._();

  static OutlineInputBorder _border(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c),
      );

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bgTop,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.cyan,
          secondary: AppColors.blue,
          surface: AppColors.card,
          error: AppColors.red,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.card,
          hintStyle: const TextStyle(color: AppColors.textSecondary),
          prefixIconColor: AppColors.textSecondary,
          suffixIconColor: AppColors.textSecondary,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: _border(AppColors.cardBorder),
          enabledBorder: _border(AppColors.cardBorder),
          focusedBorder: _border(AppColors.cyan),
          errorBorder: _border(AppColors.red),
          focusedErrorBorder: _border(AppColors.red),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: AppColors.card,
          contentTextStyle: TextStyle(color: Colors.white),
          behavior: SnackBarBehavior.floating,
        ),
      );
}
