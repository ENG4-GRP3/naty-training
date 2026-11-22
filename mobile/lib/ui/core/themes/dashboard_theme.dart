import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Cores das telas de Dashboard, Treinamentos e Histórico, que mudam com o
/// tema claro/escuro. Lidas com [DashboardColors.of].
class DashboardColors extends ThemeExtension<DashboardColors> {
  const DashboardColors._({
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.outline,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.selected,
    required this.onSelected,
    required this.textPrimary,
    required this.textSecondary,
    required this.error,
  });

  // Tons claros do Perfil e das Tarefas (ProfileColors.light)
  static const light = DashboardColors._(
    background: Color(0xFFE6E3FF),
    surface: Colors.white,
    surfaceHigh: Colors.white,
    outline: Color(0xFFC4C0E6),
    primary: Color(0xFF7B61E8),
    onPrimary: Colors.white,
    secondary: Color(0xFF1FB48F),
    selected: Color(0xFFD6CFFF),
    onSelected: Color(0xFF2E2370),
    textPrimary: Color(0xFF2E2E3A),
    textSecondary: Color(0xFF777788),
    error: Color(0xFFE53935),
  );

  static const dark = DashboardColors._(
    background: Color(0xFF121212),
    surface: Color(0xFF1E1E1E),
    surfaceHigh: Color(0xFF252525),
    outline: Color(0xFF3A3A3A),
    primary: Color(0xFFBB86FC),
    onPrimary: Color(0xFF1A0B2E),
    secondary: Color(0xFF03DAC6),
    selected: Color(0xFF03DAC6),
    onSelected: Colors.black,
    textPrimary: Color(0xFFEDEDED),
    textSecondary: Color(0xFF9E9E9E),
    error: Color(0xFFEF5350),
  );

  /// The palette of the surrounding theme; dark when it has none.
  static DashboardColors of(BuildContext context) =>
      Theme.of(context).extension<DashboardColors>() ?? dark;

  final Color background;
  final Color surface;

  /// Cartões e campos, um degrau acima de [surface].
  final Color surfaceHigh;
  final Color outline;
  final Color primary;
  final Color onPrimary;
  final Color secondary;

  /// Chips, segmentos e botão tonal escolhidos.
  final Color selected;
  final Color onSelected;
  final Color textPrimary;
  final Color textSecondary;
  final Color error;

  // Fixed palettes: nothing overrides single colours
  @override
  DashboardColors copyWith() => this;

  // Switches at once instead of fading every colour
  @override
  DashboardColors lerp(DashboardColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// Tema do AppShell (menos as abas que seguem o AppTheme) e do Histórico.
abstract final class DashboardTheme {
  static ThemeData get light => of(Brightness.light);
  static ThemeData get dark => of(Brightness.dark);

  static ThemeData of(Brightness brightness) {
    final colors = brightness == Brightness.dark
        ? DashboardColors.dark
        : DashboardColors.light;
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final textTheme = GoogleFonts.poppinsTextTheme(
      base.textTheme,
    ).apply(bodyColor: colors.textPrimary, displayColor: colors.textPrimary);

    return base.copyWith(
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.secondary,
        onSecondary: colors.onSelected,
        secondaryContainer: colors.selected,
        onSecondaryContainer: colors.onSelected,
        surface: colors.surface,
        onSurface: colors.textPrimary,
        error: colors.error,
        onError: brightness == Brightness.dark ? Colors.black : Colors.white,
        outline: colors.outline,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colors.surface,
        selectedItemColor: colors.primary,
        unselectedItemColor: colors.textSecondary,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceHigh,
        hintStyle: TextStyle(color: colors.textSecondary),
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
          borderSide: BorderSide(color: colors.primary, width: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.surfaceHigh,
        contentTextStyle: TextStyle(color: colors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      extensions: [colors],
    );
  }
}
