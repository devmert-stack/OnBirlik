import 'package:flutter/material.dart';

class OnBirlikColors {
  static const Color bgDark = Color(0xFF070D0B);
  static const Color emeraldPrimary = Color(0xFF10B981);
  static const Color goldAccent = Color(0xFFD4AF37);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color borderSubtle = Color(0x26FFFFFF);
  static const Color inputFill = Color(0xFF0E1714);
}

class OnBirlikTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: OnBirlikColors.bgDark,
      primaryColor: OnBirlikColors.emeraldPrimary,
      colorScheme: const ColorScheme.dark(
        primary: OnBirlikColors.emeraldPrimary,
        secondary: OnBirlikColors.goldAccent,
        surface: OnBirlikColors.inputFill,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: OnBirlikColors.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: OnBirlikColors.inputFill,
        hintStyle: const TextStyle(
          color: OnBirlikColors.textSecondary,
          fontSize: 13.5,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: OnBirlikColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: OnBirlikColors.emeraldPrimary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}