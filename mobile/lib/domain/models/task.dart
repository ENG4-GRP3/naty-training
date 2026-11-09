import 'package:freezed_annotation/freezed_annotation.dart';

import 'assignment.dart';
import 'quiz.dart';

part 'task.freezed.dart';

/// Where a task is in the deployment journey, in Kanban order.
///
/// [cancelled] sits outside the board, on its own screen.
enum TaskStatus { pending, scheduled, inTraining, trained, cancelled }

/// One checklist item of a task: what has to be taught, and whether it was.
@freezed
abstract class TaskStep with _$TaskStep {
  const factory TaskStep({required String name, @Default(false) bool done}) =
      _TaskStep;
}

/// A training task for a client company, shown as a card on the Kanban board
/// and as a row on the Dashboard.
@freezed
abstract class Task with _$Task {
  const factory Task({
    required String id,
    required String name,
    required TaskStatus status,
    String? businessId,
    @Default('') String businessName,

    /// Display name of whoever runs the training; free text for now.
    @Default('') String responsible,

    /// Queues ("filas") the training is for, e.g. Suporte or Administrador.
    @Default(<String>[]) List<String> queues,
    @Default(<TaskStep>[]) List<TaskStep> steps,
    DateTime? createdAt,

    /// Scheduled date while open; completion date once trained.
    DateTime? completeAt,

    /// Who the task is assigned to; null when nobody is.
    TaskAssignee? assignee,

    /// How many questions its quiz has; 0 when it has none.
    @Default(0) int quizQuestionCount,

    /// How many people it reaches and how many of them passed the quiz.
    @Default(TaskProgress()) TaskProgress progress,
  }) = _Task;

  const Task._();

  bool get allStepsDone => steps.isNotEmpty && steps.every((s) => s.done);

  bool get hasQuiz => quizQuestionCount > 0;

  /// Whether [username] is responsible for this task. `responsible` is free
  /// text with no link to an account yet, so this matches on the name.
  bool isResponsibleFor(String username) =>
      responsible.trim().toLowerCase() == username.trim().toLowerCase();

  /// Ticks or unticks step [index], moving the task along like the web board:
  /// finishing every step makes it trained, and reopening a step of a trained
  /// task puts it back in training. A cancelled task stays cancelled.
  Task withStepToggled(int index) {
    final toggled = [...steps];
    toggled[index] = toggled[index].copyWith(done: !toggled[index].done);
    final next = copyWith(steps: toggled);

    if (status == TaskStatus.cancelled) return next;
    if (next.allStepsDone) return next.copyWith(status: TaskStatus.trained);
    if (status == TaskStatus.trained) {
      return next.copyWith(status: TaskStatus.inTraining);
    }
    return next;
  }
}

/// What the task form produces, for a new task or an edited one.
@freezed
abstract class TaskDraft with _$TaskDraft {
  const factory TaskDraft({
    required String name,
    required String businessId,
    @Default('') String businessName,
    @Default('') String responsible,
    @Default(<String>[]) List<String> queues,
    @Default(<TaskStep>[]) List<TaskStep> steps,
    DateTime? scheduledFor,

    /// Who the task should be assigned to; null means nobody.
    TaskAssignee? assignee,

    /// The quiz to save with the task. On an edit, null leaves the quiz as it
    /// is; an empty draft removes it.
    QuizDraft? quiz,
  }) = _TaskDraft;

  const TaskDraft._();

  /// Whether saving this draft over [task] changes who it is assigned to.
  bool changesAssigneeOf(Task task) {
    final current = task.assignee;
    if (assignee == null) return current != null;
    return !assignee!.sameTargetAs(current);
  }

  /// The status a saved draft gets, following the web task form: all steps
  /// done means trained; a task already in training or beyond keeps its
  /// status; otherwise a date makes it scheduled and no date leaves it pending.
  TaskStatus statusFor({TaskStatus? current}) {
    if (steps.isNotEmpty && steps.every((s) => s.done)) {
      return TaskStatus.trained;
    }
    if (current != null &&
        current != TaskStatus.pending &&
        current != TaskStatus.scheduled) {
      return current;
    }
    return scheduledFor != null ? TaskStatus.scheduled : TaskStatus.pending;
  }

  /// [original] with this draft's fields applied, as it will be saved.
  Task applyTo(Task original) => original.copyWith(
    name: name,
    businessId: businessId,
    businessName: businessName,
    responsible: responsible,
    queues: queues,
    steps: steps,
    completeAt: scheduledFor,
    status: statusFor(current: original.status),
  );
}
