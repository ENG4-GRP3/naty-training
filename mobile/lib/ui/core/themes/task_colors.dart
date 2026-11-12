import 'package:flutter/material.dart';

/// Paleta de cores e gradientes utilizados na interface de Tarefas / Kanban.
abstract final class TaskColors {
  // Fundo principal (tom azulado/acinzentado bem claro como no print)
  static const Color background = Color(0xFFE4E4FF);
  static const Color cardBackground = Colors.white;

  // Painel atrás do board (valores do Figma)
  static const Color panelBackground = Color(0xFFF2F5F9);

  // Barra / cabeçalho do card roxo/índigo
  static const Color purpleHeader = Color(0xFF7667E8);

  // Sombra padrão do Figma: x0 y4 blur4 preto 25%
  static const Color shadow = Color(0x40000000);

  // Tarefas canceladas (Figma): cabeçalho do card e destaque do botão ativo
  static const Color cancelledHeader = Color(0xFFCB3537);
  static const Color cancelledAccent = Color(0xFFFF383C);

  // Sombra interna do botão Canceladas ativo: #EB5757 a 40%
  static const Color cancelledInnerShadow = Color(0x66EB5757);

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

  // Textos e ícones
  static const Color textDark = Color(0xFF2D3142);
  static const Color textMuted = Color(0xFF9098A9);
  static const Color borderSubtle = Color(0xFFE5E7EB);
}
