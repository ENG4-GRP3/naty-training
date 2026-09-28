import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta escura das telas de Dashboard, Treinamentos e Perfil.
abstract final class DashboardColors {
  static const background = Color(0xFF121212);
  static const surface = Color(0xFF1E1E1E);
  static const surfaceHigh = Color(0xFF252525);
  static const outline = Color(0xFF3A3A3A);

  static const primary = Color(0xFFBB86FC);
  static const secondary = Color(0xFF03DAC6);

  static const textPrimary = Color(0xFFEDEDED);
  static const textSecondary = Color(0xFF9E9E9E);
}

/// Tema aplicado só dentro do DashboardShell; o resto do app usa AppTheme.
abstract final class DashboardTheme {
  static ThemeData get dark {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    final textTheme = GoogleFonts.poppinsTextTheme(base.textTheme).apply(
      bodyColor: DashboardColors.textPrimary,
      displayColor: DashboardColors.textPrimary,
    );

    return base.copyWith(
      scaffoldBackgroundColor: DashboardColors.background,
      colorScheme: const ColorScheme.dark(
        primary: DashboardColors.primary,
        onPrimary: Color(0xFF1A0B2E),
        secondary: DashboardColors.secondary,
        onSecondary: Colors.black,
        surface: DashboardColors.surface,
        onSurface: DashboardColors.textPrimary,
        error: Color(0xFFEF5350),
        outline: DashboardColors.outline,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: DashboardColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          color: DashboardColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: DashboardColors.surface,
        selectedItemColor: DashboardColors.primary,
        unselectedItemColor: DashboardColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DashboardColors.surfaceHigh,
        hintStyle: const TextStyle(color: DashboardColors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(
            color: DashboardColors.primary,
            width: 1.2,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: DashboardColors.primary,
          foregroundColor: const Color(0xFF1A0B2E),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: DashboardColors.surfaceHigh,
        contentTextStyle: const TextStyle(color: DashboardColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
