import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/app_exception.dart';
import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../domain/models/task.dart';
import '../../../utils/result.dart';

/// Every task the user can see, shared by the Dashboard, Treinamentos, the
/// Kanban board and Canceladas, so a change made on one shows on all. The
/// server decides which: a USER only gets their own.
///
/// Changes are optimistic: the list updates at once, the request runs in the
/// background, and a failure puts the task back the way it was. The command
/// still returns the [Result], so the screen can say what went wrong.
class TaskListViewModel extends AsyncNotifier<List<Task>> {
  /// Writes to the same task are sent one after another. A `PUT` replaces
  /// the whole task, so two racing requests could otherwise land out of
  /// order and the older one would win.
  final _queues = <String, Future<void>>{};

  /// Bumped on every change to a task; a response only replaces the task if
  /// no newer change has been made to it since.
  final _revisions = <String, int>{};

  TaskRepository get _repository => ref.read(taskRepositoryProvider);

  @override
  Future<List<Task>> build() async {
    // Another account must never see the previous one's tasks
    ref.watch(sessionProvider.select((session) => session.value?.username));
    return _load();
  }

  Future<List<Task>> _load() async => switch (await _repository.getTasks()) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };

  /// Reloads from the server; the current list stays on screen meanwhile.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Object {
      // The failure is in `state` for the screen to render
    }
  }

  Future<Result<Task>> toggleStep(String taskId, int index) => _change(
    taskId,
    (task) => task.withStepToggled(index),
    (task) => _repository.toggleStep(task, index),
  );

  Future<Result<Task>> setStatus(
    String taskId,
    TaskStatus status, {
    DateTime? completeAt,
  }) => _change(
    taskId,
    (task) => task.copyWith(
      status: status,
      completeAt: completeAt ?? task.completeAt,
    ),
    (task) => _repository.setStatus(task, status, completeAt: completeAt),
  );

  /// Saves the task form over an existing task: its fields first, then who it
  /// is assigned to and its quiz, when the form changed them. The three are
  /// separate requests, sent one after another; the first failure stops the
  /// rest and is what comes back.
  Future<Result<Task>> edit(String taskId, TaskDraft draft) async {
    final before = _find(taskId);
    var result = await _change(
      taskId,
      draft.applyTo,
      (task) => _repository.update(draft.applyTo(task)),
    );
    if (result.isError || before == null) return result;

    if (draft.changesAssigneeOf(before)) {
      result = await assign(taskId, draft.assignee);
      if (result.isError) return result;
    }
    if (draft.quiz case final quiz?) {
      result = await saveQuiz(taskId, quiz);
    }
    return result;
  }

  /// Assigns the task to a person or a queue, or unassigns it. The server
  /// works out who that reaches, so this waits for its answer.
  Future<Result<Task>> assign(String taskId, TaskAssignee? assignee) =>
      _send(taskId, (_) => _repository.assign(taskId, assignee));

  /// Replaces the task's quiz; an empty one removes it.
  Future<Result<Task>> saveQuiz(String taskId, QuizDraft quiz) =>
      _send(taskId, (task) => _repository.saveQuiz(task, quiz));

  /// Creating needs the id the server assigns, so it is not optimistic.
  Future<Result<Task>> create(TaskDraft draft) async {
    final result = await _repository.create(draft);
    if (result case Ok(:final value)) {
      _setTasks([..._tasks, value]);
    }
    return result;
  }

  Future<Result<void>> delete(String taskId) async {
    final tasks = _tasks;
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return Result.error(_notFound);

    final removed = tasks[index];
    _setTasks([...tasks]..removeAt(index));
    final result = await _serial(taskId, () => _repository.delete(taskId));
    if (result.isError && !_tasks.any((t) => t.id == taskId)) {
      final restored = [..._tasks]
        ..insert(index.clamp(0, _tasks.length), removed);
      _setTasks(restored);
    }
    return result;
  }

  /// Applies [optimistic] now and sends [request] with the task as it was
  /// before this change — the repository applies the change itself.
  Future<Result<Task>> _change(
    String taskId,
    Task Function(Task task) optimistic,
    Future<Result<Task>> Function(Task before) request,
  ) async {
    final before = _find(taskId);
    if (before == null) return Result.error(_notFound);

    _replace(optimistic(before));
    final revision = _revisions[taskId] = (_revisions[taskId] ?? 0) + 1;

    final result = await _serial(taskId, () => request(before));
    final isLatest = _revisions[taskId] == revision;

    switch (result) {
      case Ok(:final value) when isLatest:
        _replace(value);
      case Error() when isLatest:
        _replace(before);
      case Error():
        // A newer change was built on top of this one; only the server
        // knows what survived, so ask it
        unawaited(refresh());
      case Ok():
        // A newer change is still on its way and will bring the final state
        break;
    }
    return result;
  }

  /// Sends a write that is not optimistic, after any pending write to the
  /// same task, and keeps the task the server returns unless a newer change
  /// was made meanwhile. [request] gets the task as it is when its turn comes.
  Future<Result<Task>> _send(
    String taskId,
    Future<Result<Task>> Function(Task task) request,
  ) async {
    if (_find(taskId) == null) return Result.error(_notFound);
    final revision = _revisions[taskId] = (_revisions[taskId] ?? 0) + 1;

    final result = await _serial(taskId, () {
      final current = _find(taskId);
      if (current == null) return Future.value(Result<Task>.error(_notFound));
      return request(current);
    });
    if (result case Ok(:final value) when _revisions[taskId] == revision) {
      _replace(value);
    }
    return result;
  }

  Future<R> _serial<R>(String taskId, Future<R> Function() action) {
    final next = (_queues[taskId] ?? Future<void>.value()).then(
      (_) => action(),
    );
    _queues[taskId] = next.then<void>((_) {}, onError: (_) {});
    return next;
  }

  List<Task> get _tasks => state.value ?? const [];

  Task? _find(String taskId) {
    for (final task in _tasks) {
      if (task.id == taskId) return task;
    }
    return null;
  }

  void _replace(Task task) =>
      _setTasks([for (final t in _tasks) t.id == task.id ? task : t]);

  void _setTasks(List<Task> tasks) => state = AsyncData(tasks);

  static const _notFound = ApiException(
    'Esta tarefa não existe mais. Atualize a lista.',
    statusCode: 404,
  );
}

final taskListProvider = AsyncNotifierProvider<TaskListViewModel, List<Task>>(
  TaskListViewModel.new,
);
