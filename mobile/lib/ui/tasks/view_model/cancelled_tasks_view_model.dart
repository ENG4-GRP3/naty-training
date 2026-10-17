import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/task_models.dart';
import 'tasks_state.dart';

/// ViewModel da tela de tarefas canceladas.
class CancelledTasksViewModel extends Notifier<List<TaskItem>> {
  @override
  List<TaskItem> build() => createCancelledTasks();

  /// Alterna a expansão de um card.
  void toggleExpand(int index) =>
      _update(index, (task) => task.copyWith(isExpanded: !task.isExpanded));

  /// Alterna entre mostrar as primeiras etapas ou todas ("Ver mais").
  void toggleShowAllSteps(int index) =>
      _update(index, (task) => task.copyWith(showAllSteps: !task.showAllSteps));

  /// Alterna o checkbox de uma etapa.
  void toggleStep(int index, int stepIndex) => _update(index, (task) {
    final steps = [...task.steps];
    steps[stepIndex] = steps[stepIndex].copyWith(
      isDone: !steps[stepIndex].isDone,
    );
    return task.copyWith(steps: steps);
  });

  void _update(int index, TaskItem Function(TaskItem task) change) {
    final tasks = [...state];
    tasks[index] = change(tasks[index]);
    state = tasks;
  }
}

final cancelledTasksViewModelProvider =
    NotifierProvider<CancelledTasksViewModel, List<TaskItem>>(
      CancelledTasksViewModel.new,
    );
