import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/training.dart';
import '../../../utils/result.dart';

/// Filtros do Dashboard; `null` significa "Todos".
class DashboardFilters {
  const DashboardFilters({this.status, this.department, this.query = ''});

  final TrainingStatus? status;
  final String? department;
  final String query;

  bool get isActive =>
      status != null || department != null || query.trim().isNotEmpty;

  List<Training> apply(List<Training> trainings) {
    final search = query.trim().toLowerCase();
    return trainings.where((training) {
      if (status != null && training.status != status) return false;
      if (department != null && !training.departments.contains(department)) {
        return false;
      }
      if (search.isEmpty) return true;
      return [
        training.title,
        training.company,
        training.responsible,
        ...training.departments,
      ].any((field) => field.toLowerCase().contains(search));
    }).toList();
  }
}

class DashboardFiltersViewModel extends Notifier<DashboardFilters> {
  @override
  DashboardFilters build() => const DashboardFilters();

  /// Tocar no card ativo volta para "Todos".
  void toggleStatus(TrainingStatus status) =>
      selectStatus(state.status == status ? null : status);

  void selectStatus(TrainingStatus? status) => state = DashboardFilters(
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

/// Resumo do Dashboard; falha do repositório vira AsyncError na tela.
final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final result = await ref.watch(trainingRepositoryProvider).getDashboard();
  return switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };
});

/// Aba Treinamentos: "Meus" (`true`) ou "Todos" (`false`).
final trainingsProvider = FutureProvider.family<List<Training>, bool>((
  ref,
  onlyMine,
) async {
  final result = await ref
      .watch(trainingRepositoryProvider)
      .getTrainings(onlyMine: onlyMine);
  return switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };
});

/// Comando da aba Perfil.
class ProfileViewModel extends Notifier<void> {
  @override
  void build() {}

  Future<void> signOut() => ref.read(authRepositoryProvider).signOut();
}

final profileViewModelProvider = NotifierProvider<ProfileViewModel, void>(
  ProfileViewModel.new,
);
