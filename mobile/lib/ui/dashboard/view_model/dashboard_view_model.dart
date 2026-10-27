import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/task.dart';
import '../../profile/view_model/profile_view_model.dart';
import '../../tasks/view_model/task_list_view_model.dart';

/// The four metric cards, matching the web dashboard's KPIs. Cancelled
/// trainings are reached through the status chips instead.
const dashboardMetrics = [
  TaskStatus.scheduled,
  TaskStatus.pending,
  TaskStatus.inTraining,
  TaskStatus.trained,
];

/// Dados da tela de Dashboard: quem está logado e os treinamentos visíveis.
class DashboardSummary {
  const DashboardSummary({required this.trainings, this.userName});

  final String? userName;
  final List<Task> trainings;

  int countFor(TaskStatus status) =>
      trainings.where((training) => training.status == status).length;

  /// Filas distintas, usadas no filtro por departamento.
  List<String> get departments {
    final names = {for (final t in trainings) ...t.queues};
    return names.toList()..sort();
  }
}

/// Filtros do Dashboard; `null` significa "Todos".
class DashboardFilters {
  const DashboardFilters({this.status, this.department, this.query = ''});

  final TaskStatus? status;
  final String? department;
  final String query;

  bool get isActive =>
      status != null || department != null || query.trim().isNotEmpty;

  List<Task> apply(List<Task> trainings) {
    final search = query.trim().toLowerCase();
    return trainings.where((training) {
      if (status != null && training.status != status) return false;
      if (department != null && !training.queues.contains(department)) {
        return false;
      }
      if (search.isEmpty) return true;
      return [
        training.name,
        training.businessName,
        training.responsible,
        ...training.queues,
      ].any((field) => field.toLowerCase().contains(search));
    }).toList();
  }
}

class DashboardFiltersViewModel extends Notifier<DashboardFilters> {
  @override
  DashboardFilters build() => const DashboardFilters();

  /// Tocar no card ativo volta para "Todos".
  void toggleStatus(TaskStatus status) =>
      selectStatus(state.status == status ? null : status);

  void selectStatus(TaskStatus? status) => state = DashboardFilters(
    status: status,
    department: state.department,
    query: state.query,
  );

  void selectDepartment(String? department) => state = DashboardFilters(
    status: state.status,
    department: department,
    query: state.query,
  );

  void search(String query) => state = DashboardFilters(
    status: state.status,
    department: state.department,
    query: query,
  );

  void clear() => state = const DashboardFilters();
}

final dashboardFiltersProvider =
    NotifierProvider<DashboardFiltersViewModel, DashboardFilters>(
      DashboardFiltersViewModel.new,
    );

/// Resumo do Dashboard; falha ao carregar as tarefas vira AsyncError na tela.
final dashboardSummaryProvider = Provider<AsyncValue<DashboardSummary>>((ref) {
  // The profile's first name; the login name while it loads or if it fails,
  // so a profile problem never blocks the Dashboard
  final userName =
      ref.watch(profileProvider).value?.firstName ??
      ref.watch(sessionProvider).value?.username;
  return ref
      .watch(taskListProvider)
      .whenData(
        (tasks) => DashboardSummary(userName: userName, trainings: tasks),
      );
});

/// Aba Treinamentos: "Meus" (`true`) ou "Todos" (`false`).
final trainingsProvider = Provider.family<AsyncValue<List<Task>>, bool>((
  ref,
  onlyMine,
) {
  final username = ref.watch(sessionProvider).value?.username;
  return ref.watch(taskListProvider).whenData((tasks) {
    if (!onlyMine) return tasks;
    if (username == null) return const <Task>[];
    return tasks.where((task) => task.isResponsibleFor(username)).toList();
  });
});
