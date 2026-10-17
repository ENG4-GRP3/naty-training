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

  // Chips de perfis / tags
  static const Color chipSuporte = Color(0xFFC5C038);
  static const Color chipAdmin = Color(0xFFD32F2F);
  static const Color chipMaster = Color(0xFF3F51B5);
  static const Color chipAnalista = Color(0xFF4CAF50);

  // Textos e ícones
  static const Color textDark = Color(0xFF2D3142);
  static const Color textMuted = Color(0xFF9098A9);
  static const Color borderSubtle = Color(0xFFE5E7EB);
}
