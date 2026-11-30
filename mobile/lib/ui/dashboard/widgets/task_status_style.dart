import 'package:flutter/material.dart';

import '../../../domain/models/task.dart';

/// Rótulo, cor e ícone de cada situação.
extension TaskStatusStyle on TaskStatus {
  String get label => switch (this) {
    TaskStatus.scheduled => 'Agendado',
    TaskStatus.pending => 'Pendente',
    TaskStatus.inTraining => 'Em treinamento',
    TaskStatus.cancelled => 'Cancelado',
    TaskStatus.trained => 'Treinado',
  };

  String get plural => switch (this) {
    TaskStatus.scheduled => 'Agendados',
    TaskStatus.pending => 'Pendentes',
    TaskStatus.inTraining => 'Em treinamento',
    TaskStatus.cancelled => 'Cancelados',
    TaskStatus.trained => 'Treinados',
  };

  /// The status hue for the surrounding theme: deeper on light backgrounds,
  /// where the bright tones of the dark theme lose contrast.
  Color colorIn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? _darkColor
      : _lightColor;

  Color get _darkColor => switch (this) {
    TaskStatus.scheduled => const Color(0xFF4FB3E8),
    TaskStatus.pending => const Color(0xFFFFA726),
    // Same purple as the web KPI card
    TaskStatus.inTraining => const Color(0xFF8B5CF6),
    TaskStatus.cancelled => const Color(0xFFEF5350),
    TaskStatus.trained => const Color(0xFF66D14F),
  };

  Color get _lightColor => switch (this) {
    TaskStatus.scheduled => const Color(0xFF0B84C6),
    TaskStatus.pending => const Color(0xFFE07000),
    TaskStatus.inTraining => const Color(0xFF7C3AED),
    TaskStatus.cancelled => const Color(0xFFD32F2F),
    TaskStatus.trained => const Color(0xFF2E9A3A),
  };

  IconData get icon => switch (this) {
    TaskStatus.scheduled => Icons.alarm_on_rounded,
    TaskStatus.pending => Icons.error_outline_rounded,
    TaskStatus.inTraining => Icons.model_training_rounded,
    TaskStatus.cancelled => Icons.cancel_outlined,
    TaskStatus.trained => Icons.check_circle_outline_rounded,
  };
}
