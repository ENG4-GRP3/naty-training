import '../../../domain/models/task.dart';
import '../../../utils/result.dart';

/// Tasks shown on the Dashboard, Treinamentos and the Kanban board.
///
/// Every write returns the task as the server saved it, which the caller
/// should keep instead of its own optimistic copy.
abstract interface class TaskRepository {
  /// Every task the signed-in user may see.
  Future<Result<List<Task>>> getTasks();

  Future<Result<Task>> create(TaskDraft draft);

  /// Saves [task] as given, replacing what the server holds.
  Future<Result<Task>> update(Task task);

  /// Moves [task] to [status]. [completeAt] sets the scheduled date; leaving
  /// it out keeps the current one.
  Future<Result<Task>> setStatus(
    Task task,
    TaskStatus status, {
    DateTime? completeAt,
  });

  /// Ticks or unticks step [index] of [task], applying
  /// [Task.withStepToggled]'s status rule.
  Future<Result<Task>> toggleStep(Task task, int index);

  Future<Result<void>> delete(String id);
}
