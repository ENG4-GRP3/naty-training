import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../domain/models/task.dart';
import '../../../utils/result.dart';

/// Tasks shown on the Dashboard, Treinamentos and the Kanban board.
///
/// Every write returns the task as the server saved it, which the caller
/// should keep instead of its own optimistic copy.
abstract interface class TaskRepository {
  /// Every task the signed-in user may see.
  Future<Result<List<Task>>> getTasks();

  /// Creates the task together with the draft's assignee and quiz, if any.
  Future<Result<Task>> create(TaskDraft draft);

  /// Saves [task] as given, replacing what the server holds. Its assignee and
  /// quiz are not part of this; see [assign] and [saveQuiz].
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

  /// The task's quiz with its answers, for editing. Admins and supervisors.
  Future<Result<AuthoredQuiz>> getQuiz(String taskId);

  /// Replaces [task]'s quiz with [quiz] (an empty one removes it) and returns
  /// the task with its new question count. Fails once someone answered it.
  Future<Result<Task>> saveQuiz(Task task, QuizDraft quiz);

  /// Assigns the task to [assignee], or unassigns it when null.
  Future<Result<Task>> assign(String taskId, TaskAssignee? assignee);

  /// Each person the task reaches and how far they have got.
  Future<Result<List<AssigneeProgress>>> getProgress(String taskId);
}
