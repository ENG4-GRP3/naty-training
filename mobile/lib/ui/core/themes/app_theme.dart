import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dashboard_theme.dart';
import 'login_colors.dart';
import 'profile_colors.dart';
import 'task_colors.dart';

/// Material 3 themes for the app.
///
/// Both themes are seeded from one brand colour so light and dark stay in
/// step; adjust [_seed] to match the web frontend's palette.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF2E6B5E);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  /// The app's light or dark theme, under whatever theme the current page
  /// put on top (the Dashboard has its own).
  static ThemeData of(BuildContext context) =>
      Theme.of(Navigator.of(context).context);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    var colorScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    if (isDark) {
      // Neutral greys of the Dashboard instead of the seed's green tint
      colorScheme = colorScheme.copyWith(
        surface: DashboardColors.dark.surface,
        onSurface: DashboardColors.dark.textPrimary,
        onSurfaceVariant: DashboardColors.dark.textSecondary,
        surfaceContainerLowest: DashboardColors.dark.background,
        surfaceContainerLow: DashboardColors.dark.surface,
        surfaceContainer: DashboardColors.dark.surface,
        surfaceContainerHigh: DashboardColors.dark.surfaceHigh,
        surfaceContainerHighest: DashboardColors.dark.surfaceHigh,
        outline: DashboardColors.dark.outline,
        outlineVariant: DashboardColors.dark.outline,
      );
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // Poppins is the prototype's font (Figma)
      textTheme: GoogleFonts.poppinsTextTheme(
        ThemeData(brightness: brightness).textTheme,
      ),
      scaffoldBackgroundColor: isDark
          ? DashboardColors.dark.background
          : colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark
            ? DashboardColors.dark.background
            : colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      extensions: [
        if (isDark) TaskColors.dark else TaskColors.light,
        if (isDark) ProfileColors.dark else ProfileColors.light,
        if (isDark) LoginColors.dark else LoginColors.light,
      ],
    );
  }
}
