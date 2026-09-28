/// Situação de um treinamento, na ordem dos cards do dashboard.
enum TrainingStatus { scheduled, pending, cancelled, trained }

/// Uma linha da tabela web (Task | Empresa | Responsável | Situação | Departamento).
class Training {
  const Training({
    required this.id,
    required this.title,
    required this.company,
    required this.responsible,
    required this.status,
    this.departments = const [],
  });

  final int id;
  final String title;
  final String company;
  final String responsible;
  final TrainingStatus status;
  final List<String> departments;
}

/// Dados da tela de Dashboard: quem está logado e os treinamentos visíveis.
class DashboardSummary {
  const DashboardSummary({required this.trainings, this.userName});

  final String? userName;
  final List<Training> trainings;

  int countFor(TrainingStatus status) =>
      trainings.where((training) => training.status == status).length;

  /// Departamentos distintos, usados no filtro.
  List<String> get departments {
    final names = {for (final t in trainings) ...t.departments};
    return names.toList()..sort();
  }
}
