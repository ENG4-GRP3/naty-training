import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tasks_state.dart';

/// ViewModel para gerenciar a lista de tarefas e interações do usuário.
class TasksViewModel extends Notifier<TasksScreenState> {
  @override
  TasksScreenState build() => createInitialTasksState();

  /// Alterna a expansão de um card de tarefa.
  void toggleExpand(int sectionIndex, int taskIndex) {
    final sections = [...state.sections];
    final section = sections[sectionIndex];
    final tasks = [...section.tasks];
    final task = tasks[taskIndex];

    tasks[taskIndex] = task.copyWith(isExpanded: !task.isExpanded);
    sections[sectionIndex] = section.copyWith(tasks: tasks);

    state = state.copyWith(sections: sections);
  }

  /// Alterna entre mostrar as primeiras etapas ou todas ("Ver mais").
  void toggleShowAllSteps(int sectionIndex, int taskIndex) {
    final sections = [...state.sections];
    final section = sections[sectionIndex];
    final tasks = [...section.tasks];
    final task = tasks[taskIndex];

    tasks[taskIndex] = task.copyWith(showAllSteps: !task.showAllSteps);
    sections[sectionIndex] = section.copyWith(tasks: tasks);

    state = state.copyWith(sections: sections);
  }

  /// Alterna o checkbox de uma etapa dentro da tarefa.
  void toggleStep(int sectionIndex, int taskIndex, int stepIndex) {
    final sections = [...state.sections];
    final section = sections[sectionIndex];
    final tasks = [...section.tasks];
    final task = tasks[taskIndex];
    final steps = [...task.steps];

    final step = steps[stepIndex];
    steps[stepIndex] = step.copyWith(isDone: !step.isDone);
    tasks[taskIndex] = task.copyWith(steps: steps);
    sections[sectionIndex] = section.copyWith(tasks: tasks);

    state = state.copyWith(sections: sections);
  }
}

final tasksViewModelProvider =
    NotifierProvider<TasksViewModel, TasksScreenState>(TasksViewModel.new);
