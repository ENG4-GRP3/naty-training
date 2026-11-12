import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../domain/models/task.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/model/assignment_dtos.dart';
import '../../services/api/model/quiz_dtos.dart';
import '../../services/api/model/task_request_dto.dart';
import '../../services/api/task_api_service.dart';
import 'task_repository.dart';

/// [TaskRepository] backed by the Spring Boot `TaskController`.
///
/// The backend only offers a full `PUT` for now, so status changes and step
/// toggles send the whole task with the change applied — the same thing the
/// web board does.
class TaskRepositoryRemote implements TaskRepository {
  TaskRepositoryRemote({required TaskApiService api}) : _api = api;

  final TaskApiService _api;

  @override
  Future<Result<List<Task>>> getTasks() => guardApiCall(() async {
    final tasks = await _api.getTasks();
    return [for (final task in tasks) task.toDomain()];
  });

  @override
  Future<Result<Task>> create(TaskDraft draft) => guardApiCall(() async {
    final saved = await _api.createTask(TaskRequestDto.fromDraft(draft));
    return saved.toDomain();
  });

  @override
  Future<Result<Task>> update(Task task) => guardApiCall(() async {
    final saved = await _api.updateTask(task.id, TaskRequestDto.fromTask(task));
    return saved.toDomain();
  });

  @override
  Future<Result<Task>> setStatus(
    Task task,
    TaskStatus status, {
    DateTime? completeAt,
  }) => update(
    task.copyWith(status: status, completeAt: completeAt ?? task.completeAt),
  );

  @override
  Future<Result<Task>> toggleStep(Task task, int index) =>
      update(task.withStepToggled(index));

  @override
  Future<Result<void>> delete(String id) =>
      guardApiCall(() => _api.deleteTask(id));

  @override
  Future<Result<AuthoredQuiz>> getQuiz(String taskId) =>
      guardApiCall(() async => (await _api.getQuiz(taskId)).toDomain());

  @override
  Future<Result<Task>> saveQuiz(Task task, QuizDraft quiz) =>
      guardApiCall(() async {
        final saved = await _api.saveQuiz(
          task.id,
          QuizRequestDto.fromDraft(quiz),
        );
        // The quiz endpoint answers with the quiz, not the task
        return task.copyWith(quizQuestionCount: saved.questions.length);
      });

  @override
  Future<Result<Task>> assign(String taskId, TaskAssignee? assignee) =>
      guardApiCall(() async {
        final saved = await _api.assign(
          taskId,
          AssigneeRequestDto.fromDomain(assignee),
        );
        return saved.toDomain();
      });

  @override
  Future<Result<List<AssigneeProgress>>> getProgress(String taskId) =>
      guardApiCall(() async {
        final rows = await _api.getProgress(taskId);
        return [for (final row in rows) row.toDomain()];
      });
}
