import 'package:flutter/material.dart';

/// Paleta de cores e gradientes utilizados na interface de Tarefas / Kanban.
///
/// As cores estáticas valem nos dois temas; as de instância mudam com o
/// claro/escuro e são lidas com [TaskColors.of].
class TaskColors extends ThemeExtension<TaskColors> {
  const TaskColors._({
    required this.background,
    required this.panelBackground,
    required this.cardBackground,
    required this.box,
    required this.raised,
    required this.textDark,
    required this.textMuted,
    required this.textSubtle,
    required this.stepText,
    required this.divider,
    required this.borderSubtle,
    required this.formLabel,
    required this.formHint,
    required this.formText,
    required this.formTitle,
    required this.formGlass,
    required this.iconTint,
    required this.queueTextLift,
  });

  static const light = TaskColors._(
    // Fundo principal (tom azulado/acinzentado bem claro como no print)
    background: Color(0xFFE4E4FF),
    // Painel atrás do board (valores do Figma)
    panelBackground: Color(0xFFF2F5F9),
    cardBackground: Colors.white,
    // Fundo das caixas Fixo/Etapas e dos campos no Figma
    box: Color(0xFFF0F0F0),
    raised: Colors.white,
    textDark: Color(0xFF2D3142),
    textMuted: Color(0xFF9098A9),
    textSubtle: Color(0xFF9CA3AF),
    stepText: Color(0xFF6B7280),
    // Barra "|" entre ícone e rótulo dos botões
    divider: Color(0xFFD0D3D9),
    borderSubtle: Color(0xFFE5E7EB),
    formLabel: Color(0xFF454545),
    formHint: Color(0xFF808080),
    formText: Color(0xFF535353),
    formTitle: Color(0xFF06002A),
    // Vidro escuro atrás das folhas de criação
    formGlass: Color(0x803D3D3D),
    iconTint: null,
    queueTextLift: 0,
  );

  // Tons do Dashboard (DashboardColors), com cartões um degrau acima do painel
  static const dark = TaskColors._(
    background: Color(0xFF121212),
    panelBackground: Color(0xFF1E1E1E),
    cardBackground: Color(0xFF2A2A2A),
    box: Color(0xFF1E1E1E),
    raised: Color(0xFF2A2A2A),
    textDark: Color(0xFFEDEDED),
    textMuted: Color(0xFF9E9E9E),
    textSubtle: Color(0xFF8A8A8A),
    stepText: Color(0xFFC8C8C8),
    divider: Color(0xFF4A4A4A),
    borderSubtle: Color(0xFF3A3A3A),
    formLabel: Color(0xFFD0D0D0),
    formHint: Color(0xFF8A8A8A),
    formText: Color(0xFFC8C8C8),
    formTitle: Color(0xFFEDEDED),
    formGlass: Color(0x99000000),
    iconTint: Color(0xFFC8C8C8),
    queueTextLift: 0.4,
  );

  /// The palette of the surrounding theme; light when it has none.
  static TaskColors of(BuildContext context) =>
      Theme.of(context).extension<TaskColors>() ?? light;

  final Color background;
  final Color panelBackground;
  final Color cardBackground;
  final Color box;

  /// Superfície dos botões ([RaisedSurface]).
  final Color raised;
  final Color textDark;
  final Color textMuted;
  final Color textSubtle;
  final Color stepText;
  final Color divider;
  final Color borderSubtle;
  final Color formLabel;
  final Color formHint;
  final Color formText;
  final Color formTitle;
  final Color formGlass;

  /// Repaints the grey SVG icons, which carry their light-theme colour.
  final Color? iconTint;

  ColorFilter? get iconFilter => switch (iconTint) {
    final tint? => ColorFilter.mode(tint, BlendMode.srcIn),
    null => null,
  };

  /// How far queue names written in their colour move towards white, so the
  /// darker queue colours stay legible on dark rows.
  final double queueTextLift;

  Color queueText(String name) =>
      Color.lerp(queue(name), Colors.white, queueTextLift)!;

  // Fixed palettes: nothing overrides single colours
  @override
  TaskColors copyWith() => this;

  // Switches at once instead of fading every colour
  @override
  TaskColors lerp(TaskColors? other, double t) =>
      t < 0.5 || other == null ? this : other;

  // Barra / cabeçalho do card roxo/índigo
  static const Color purpleHeader = Color(0xFF7667E8);

  // Sombra padrão do Figma: x0 y4 blur4 preto 25%
  static const Color shadow = Color(0x40000000);

  // Tarefas canceladas (Figma): cabeçalho do card e destaque do botão ativo
  static const Color cancelledHeader = Color(0xFFCB3537);
  static const Color cancelledAccent = Color(0xFFFF383C);

  // Sombra interna do botão Canceladas ativo: #EB5757 a 40%
  static const Color cancelledInnerShadow = Color(0x66EB5757);

  // Formulários de criação (Figma "Criar Tarefas")
  static const LinearGradient formHeaderGradient = LinearGradient(
    colors: [Color(0xFF7667E8), Color(0xFF3E367B)],
  );
  static const LinearGradient formAccentGradient = LinearGradient(
    colors: [Color(0xFF39DFB7), Color(0xFF7667E8)],
  );
  static const Color formSave = Color(0xFF26BD18);

  // Faixa do status (gradiente verde água)
  static const LinearGradient statusGradient = LinearGradient(
    colors: [Color(0xFF18BD95), Color(0xFF46F0C6)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // Chips das filas (cores do Figma); filas novas recebem uma cor estável
  static const Map<String, Color> _queueColors = {
    'suporte': Color(0xFFB5B544),
    'administrador': Color(0xFFB54446),
    'master': Color(0xFF445EB5),
    'analista': Color(0xFF5BB544),
    'comercial': Color(0xFF3498DB),
  };

  static const List<Color> _fallbackQueueColors = [
    Color(0xFF8E44AD),
    Color(0xFF16A085),
    Color(0xFFD35400),
    Color(0xFF2C3E50),
    Color(0xFFC0392B),
  ];

  static Color queue(String name) {
    final key = name.trim().toLowerCase();
    final known = _queueColors[key];
    if (known != null) return known;
    // Sum of code units, so a queue keeps its colour across launches
    final seed = key.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    return _fallbackQueueColors[seed % _fallbackQueueColors.length];
  }
}
