import 'package:flutter/material.dart';

/// Cores das telas Perfil, Alterar Senha, Recuperar senha e Usuários, que
/// mudam com o tema claro/escuro. Lidas com [ProfileColors.of].
class ProfileColors extends ThemeExtension<ProfileColors> {
  const ProfileColors._({
    required this.background,
    required this.card,
    required this.field,
    required this.heading,
    required this.strong,
    required this.section,
    required this.label,
    required this.value,
    required this.hint,
    required this.line,
    required this.avatarFill,
    required this.editBadge,
    required this.navy,
    required this.formLabel,
    required this.passwordHint,
    required this.passwordIcon,
    required this.backLink,
    required this.fieldBorder,
  });

  static const light = ProfileColors._(
    background: Color(0xFFE6E3FF),
    card: Colors.white,
    field: Colors.white,
    heading: Color(0xFF3A3A4A),
    strong: Color(0xFF2E2E3A),
    section: Color(0xFF555566),
    label: Color(0xFF333344),
    value: Color(0xFF777788),
    hint: Color(0xFFB0B0BC),
    line: Color(0xFF8A8A8A),
    avatarFill: Color(0xFFD9D6F5),
    editBadge: Color(0xFF3A3A4A),
    navy: Color(0xFF1B1464),
    formLabel: Colors.black,
    passwordHint: Color(0xFFB5B5C0),
    passwordIcon: Color(0xFF9A9AA8),
    backLink: Color(0xFF777493),
    fieldBorder: Color(0xFFE1E1E5),
  );

  // Tons do Dashboard (DashboardColors)
  static const dark = ProfileColors._(
    background: Color(0xFF121212),
    card: Color(0xFF1E1E1E),
    field: Color(0xFF2A2A2A),
    heading: Color(0xFFEDEDED),
    strong: Color(0xFFEDEDED),
    section: Color(0xFFC8C8C8),
    label: Color(0xFFD0D0D0),
    value: Color(0xFF9E9E9E),
    hint: Color(0xFF6E6E6E),
    line: Color(0xFF5A5A5A),
    avatarFill: Color(0xFF3A3550),
    editBadge: Color(0xFF5A5A6A),
    navy: Color(0xFFB7AEFF),
    formLabel: Color(0xFFEDEDED),
    passwordHint: Color(0xFF6E6E6E),
    passwordIcon: Color(0xFF9E9E9E),
    backLink: Color(0xFF9E9E9E),
    fieldBorder: Color(0xFF3A3A3A),
  );

  /// The palette of the surrounding theme; light when it has none.
  static ProfileColors of(BuildContext context) =>
      Theme.of(context).extension<ProfileColors>() ?? light;

  final Color background;

  /// Cartão grande abaixo do título.
  final Color card;

  /// Campos e caixas com sombra sobre o cartão.
  final Color field;
  final Color heading;

  /// Nome editável no Perfil.
  final Color strong;
  final Color section;
  final Color label;
  final Color value;
  final Color hint;
  final Color line;
  final Color avatarFill;
  final Color editBadge;

  /// "Alterar Senha" e "Sair".
  final Color navy;
  final Color formLabel;
  final Color passwordHint;
  final Color passwordIcon;

  /// Voltar e título do Recuperar senha.
  final Color backLink;
  final Color fieldBorder;

  // Fixed palettes: nothing overrides single colours
  @override
  ProfileColors copyWith() => this;

  // Switches at once instead of fading every colour
  @override
  ProfileColors lerp(ProfileColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}
