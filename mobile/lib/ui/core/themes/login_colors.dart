import 'package:flutter/material.dart';

/// Login palette, taken from the web frontend's `login-form.module.css`.
abstract final class LoginColors {
  static const Color background = Color(0xFF5A45E2);

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF1B0F63), Color(0xFF5A45E2)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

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

  static const Color inputText = Color(0xFF454545);

  // inputText at 26% opacity
  static const Color hint = Color(0x42454545);

  // VerdinhoNaty
  static const Color focus = Color(0xFF39DFB7);

  static const Color error = Color(0xFFFF4949);
}
