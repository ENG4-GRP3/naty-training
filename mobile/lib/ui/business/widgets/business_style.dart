import 'package:flutter/material.dart';

import '../../../domain/models/business_model.dart';

/// The colours of the Empresas screen, from the mockup. They hold in the
/// light and the dark theme alike, as the Usuários cards do.
abstract final class BusinessPalette {
  static const Color primary = Color(0xFF7B61E8);
  static const Color blue = Color(0xFF4FB3E8);
  static const Color green = Color(0xFF3FBF3F);
  static const Color red = Color(0xFFE5484D);
  static const Color orange = Color(0xFFFF9F1C);
}

/// Label and badge colour of each situation.
extension BusinessSituationStyle on BusinessSituation {
  String get label => switch (this) {
    BusinessSituation.active => 'Ativa',
    BusinessSituation.pending => 'Pendente',
    BusinessSituation.inactive => 'Inativa',
    BusinessSituation.completed => 'Concluída',
  };

  Color get color => switch (this) {
    BusinessSituation.active => BusinessPalette.green,
    BusinessSituation.pending => BusinessPalette.orange,
    BusinessSituation.inactive => BusinessPalette.red,
    BusinessSituation.completed => BusinessPalette.blue,
  };
}
