/// Modelo que representa um passo / etapa da lista de checagem de uma tarefa.
class TaskStepItem {
  const TaskStepItem({required this.title, this.isDone = false});

  final String title;
  final bool isDone;

  TaskStepItem copyWith({String? title, bool? isDone}) {
    return TaskStepItem(
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }
}

/// Modelo que representa uma tag/perfil associado à tarefa.
class TaskRoleTag {
  const TaskRoleTag({required this.label, required this.colorHex});

  final String label;
  final int colorHex;
}

/// Modelo com as informações da tarefa exibida na tela.
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.date,
    this.roles = const [],
    this.steps = const [],
    this.isExpanded = false,
    this.showAllSteps = false,
    this.description,
  });

  final String id;
  final String title;
  final String date;
  final List<TaskRoleTag> roles;
  final List<TaskStepItem> steps;
  final bool isExpanded;
  final bool showAllSteps;
  final String? description;

  TaskItem copyWith({
    String? id,
    String? title,
    String? date,
    List<TaskRoleTag>? roles,
    List<TaskStepItem>? steps,
    bool? isExpanded,
    bool? showAllSteps,
    String? description,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      roles: roles ?? this.roles,
      steps: steps ?? this.steps,
      isExpanded: isExpanded ?? this.isExpanded,
      showAllSteps: showAllSteps ?? this.showAllSteps,
      description: description ?? this.description,
    );
  }
}

/// Seção/Estágio do Kanban com suas tarefas associadas.
class TaskSection {
  const TaskSection({required this.title, required this.tasks});

  final String title;
  final List<TaskItem> tasks;

  TaskSection copyWith({String? title, List<TaskItem>? tasks}) {
    return TaskSection(title: title ?? this.title, tasks: tasks ?? this.tasks);
  }
}
