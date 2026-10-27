import '../../../../domain/models/task.dart';

/// How the backend stores a task's steps, queues and status as strings.
///
/// The web app (`task-modal.tsx`) writes the same encodings and the backend's
/// `AuditService` reads them to label timeline events, so all three must
/// agree. Change them together or not at all.
abstract final class TaskWireFormat {
  static const _stepSeparator = '|';
  static const _doneSeparator = '::';
  static const _queueSeparator = ',';

  /// `task.step`: `"1::Ensinar a editar|0::Ensinar a remover"`.
  static List<TaskStep> decodeSteps(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    return [
      for (final piece in raw.split(_stepSeparator))
        if (piece.isNotEmpty) _decodeStep(piece),
    ];
  }

  static TaskStep _decodeStep(String piece) {
    final split = piece.indexOf(_doneSeparator);
    if (split == -1) return TaskStep(name: piece);
    return TaskStep(
      name: piece.substring(split + _doneSeparator.length),
      done: piece.substring(0, split) == '1',
    );
  }

  /// A `|` inside a name would split the step, so it becomes `/` as on the web.
  static String encodeSteps(List<TaskStep> steps) => steps
      .map(
        (s) =>
            '${s.done ? '1' : '0'}$_doneSeparator'
            '${s.name.replaceAll(_stepSeparator, '/')}',
      )
      .join(_stepSeparator);

  /// `task.department`: `"Suporte,Administrador"`.
  static List<String> decodeQueues(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    return [
      for (final queue in raw.split(_queueSeparator))
        if (queue.trim().isNotEmpty) queue.trim(),
    ];
  }

  static String encodeQueues(List<String> queues) =>
      queues.join(_queueSeparator);

  static const _statuses = {
    TaskStatus.pending: 'pendente',
    TaskStatus.scheduled: 'agendado',
    TaskStatus.inTraining: 'em treinamento',
    TaskStatus.trained: 'concluido',
    TaskStatus.cancelled: 'cancelado',
  };

  static String encodeStatus(TaskStatus status) => _statuses[status]!;

  /// Unknown values land in [TaskStatus.pending] rather than failing the
  /// whole list; the database constraint makes them unlikely anyway.
  static TaskStatus decodeStatus(String raw) {
    final normalised = raw.trim().toLowerCase();
    for (final MapEntry(:key, :value) in _statuses.entries) {
      if (value == normalised) return key;
    }
    return TaskStatus.pending;
  }
}
