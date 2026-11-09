import 'package:freezed_annotation/freezed_annotation.dart';

import 'task.dart';

part 'assignment.freezed.dart';

/// Whether a task goes to one person or to everyone in a queue.
enum AssigneeType { user, queue }

/// Who a task is assigned to. Assigned to a queue, it reaches every member,
/// including people who join the queue later.
@freezed
abstract class TaskAssignee with _$TaskAssignee {
  const factory TaskAssignee({
    required AssigneeType type,

    /// The person's id for [AssigneeType.user], the queue's for
    /// [AssigneeType.queue].
    required String id,
    @Default('') String name,
  }) = _TaskAssignee;

  const TaskAssignee._();

  /// "Fila Suporte" or the person's name, as cards show it.
  String get label => switch (type) {
    AssigneeType.queue => 'Fila $name',
    AssigneeType.user => name,
  };

  /// Same target, whatever the name says.
  bool sameTargetAs(TaskAssignee? other) =>
      other != null && other.type == type && other.id == id;
}

/// How many people a task reaches, and how far they have got with its quiz.
@freezed
abstract class TaskProgress with _$TaskProgress {
  const factory TaskProgress({
    @Default(0) int assigned,

    /// Of [assigned], how many passed the quiz.
    @Default(0) int completed,

    /// Of [assigned], how many tried and have not passed yet.
    @Default(0) int inProgress,
  }) = _TaskProgress;

  const TaskProgress._();

  /// Share of people who passed, from 0 to 1.
  double get fraction => assigned == 0 ? 0 : completed / assigned;
}

/// One person's progress on a task's quiz.
enum AssignmentStatus { pending, inProgress, completed }

/// A task assigned to the signed-in user, as their Tarefas tab lists it.
@freezed
abstract class MyAssignment with _$MyAssignment {
  const factory MyAssignment({
    required String id,
    required String taskId,
    required String taskName,
    @Default('') String businessName,
    required TaskStatus taskStatus,
    required AssignmentStatus status,
    @Default(0) int attempts,
    int? bestScore,

    /// 0 when the task has no quiz yet.
    @Default(0) int questionCount,
    DateTime? assignedAt,
    DateTime? completedAt,
  }) = _MyAssignment;

  const MyAssignment._();

  bool get hasQuiz => questionCount > 0;

  bool get isCompleted => status == AssignmentStatus.completed;
}

/// One person a task reaches, as the admin sees their progress.
@freezed
abstract class AssigneeProgress with _$AssigneeProgress {
  const factory AssigneeProgress({
    required String assignmentId,
    required String personId,
    required String personName,

    /// The queue it reached them through; null when assigned to them directly.
    String? queueName,
    required AssignmentStatus status,
    @Default(0) int attempts,
    int? bestScore,
    DateTime? lastAttemptAt,
    DateTime? completedAt,
  }) = _AssigneeProgress;
}
