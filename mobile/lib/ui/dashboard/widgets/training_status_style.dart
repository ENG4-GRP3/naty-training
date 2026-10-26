import 'package:flutter/material.dart';

import '../../../domain/models/training.dart';

/// Rótulo, cor e ícone de cada situação no tema escuro.
extension TrainingStatusStyle on TrainingStatus {
  String get label => switch (this) {
    TrainingStatus.scheduled => 'Agendado',
    TrainingStatus.pending => 'Pendente',
    TrainingStatus.cancelled => 'Cancelado',
    TrainingStatus.trained => 'Treinado',
  };

  String get plural => switch (this) {
    TrainingStatus.scheduled => 'Agendados',
    TrainingStatus.pending => 'Pendentes',
    TrainingStatus.cancelled => 'Cancelados',
    TrainingStatus.trained => 'Treinados',
  };

  Color get color => switch (this) {
    TrainingStatus.scheduled => const Color(0xFF4FB3E8),
    TrainingStatus.pending => const Color(0xFFFFA726),
    TrainingStatus.cancelled => const Color(0xFFEF5350),
    TrainingStatus.trained => const Color(0xFF66D14F),
  };

  IconData get icon => switch (this) {
    TrainingStatus.scheduled => Icons.alarm_on_rounded,
    TrainingStatus.pending => Icons.error_outline_rounded,
    TrainingStatus.cancelled => Icons.cancel_outlined,
    TrainingStatus.trained => Icons.check_circle_outline_rounded,
  };
}
