import '../../../domain/models/task.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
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
}
