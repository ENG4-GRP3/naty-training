import 'package:flutter/material.dart';

import '../../../domain/models/task.dart';

/// Rótulo, cor e ícone de cada situação no tema escuro.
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

  Color get color => switch (this) {
    TaskStatus.scheduled => const Color(0xFF4FB3E8),
    TaskStatus.pending => const Color(0xFFFFA726),
    // Same purple as the web KPI card
    TaskStatus.inTraining => const Color(0xFF8B5CF6),
    TaskStatus.cancelled => const Color(0xFFEF5350),
    TaskStatus.trained => const Color(0xFF66D14F),
  };

  IconData get icon => switch (this) {
    TaskStatus.scheduled => Icons.alarm_on_rounded,
    TaskStatus.pending => Icons.error_outline_rounded,
    TaskStatus.inTraining => Icons.model_training_rounded,
    TaskStatus.cancelled => Icons.cancel_outlined,
    TaskStatus.trained => Icons.check_circle_outline_rounded,
  };
}
