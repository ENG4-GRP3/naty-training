import 'package:flutter/material.dart';

/// Login palette, taken from the web frontend's `login-form.module.css`.
/// The colours that change with the light/dark theme are read with
/// [LoginColors.of].
class LoginColors extends ThemeExtension<LoginColors> {
  const LoginColors._({
    required this.background,
    required this.backgroundGradient,
    required this.inputText,
    required this.hint,
    required this.googleFill,
    required this.googleText,
    required this.googleBorder,
  });

  static const light = LoginColors._(
    background: Color(0xFF5A45E2),
    backgroundGradient: LinearGradient(
      colors: [Color(0xFF1B0F63), Color(0xFF5A45E2)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    inputText: Color(0xFF454545),
    // inputText at 26% opacity
    hint: Color(0x42454545),
    googleFill: Colors.white,
    googleText: Color(0xFF3C4043),
    googleBorder: null,
  );

  // Greys of the Dashboard; the Google button uses Google's dark style
  static const dark = LoginColors._(
    background: Color(0xFF121212),
    backgroundGradient: LinearGradient(
      colors: [Color(0xFF121212), Color(0xFF1E1E1E)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    inputText: Color(0xFFEDEDED),
    hint: Color(0xFF6E6E6E),
    googleFill: Color(0xFF131314),
    googleText: Color(0xFFE3E3E3),
    googleBorder: Color(0xFF8E918F),
  );

  /// The palette of the surrounding theme; light when it has none.
  static LoginColors of(BuildContext context) =>
      Theme.of(context).extension<LoginColors>() ?? light;

  // Purple panel behind the form, lighter at the top
  static const LinearGradient panelGradient = LinearGradient(
    colors: [Color(0xFF5A45E2), Color(0xFF1B0F63)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // "Entrar": RoxinhoNaty → VerdinhoNaty, right to left (CSS 277deg)
  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFF7667E8), Color(0xFF39DFB7)],
    begin: Alignment.centerRight,
    end: Alignment.centerLeft,
  );

  // VerdinhoNaty
  static const Color focus = Color(0xFF39DFB7);

  static const Color error = Color(0xFFFF4949);

  final Color background;
  final LinearGradient backgroundGradient;
  final Color inputText;
  final Color hint;
  final Color googleFill;
  final Color googleText;

  /// Outline of the Google button; none on the light gradient.
  final Color? googleBorder;

  // Fixed palettes: nothing overrides single colours
  @override
  LoginColors copyWith() => this;

  // Switches at once instead of fading every colour
  @override
  LoginColors lerp(LoginColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}
