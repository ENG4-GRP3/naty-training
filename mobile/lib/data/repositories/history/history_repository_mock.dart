import 'dart:convert';
import 'dart:typed_data';

import '../../../domain/models/audit_event.dart';
import '../../../domain/models/task.dart';
import '../../../utils/result.dart';
import '../task/task_repository_mock.dart';
import 'history_repository.dart';

/// In-memory [HistoryRepository] for `USE_MOCKS=true` and for tests: a
/// creation event per seeded task, a few moves, and quiz attempts.
class HistoryRepositoryMock implements HistoryRepository {
  HistoryRepositoryMock({
    this.latency = const Duration(milliseconds: 400),
    List<AuditEvent>? seed,
  }) : _events = seed ?? seedHistory();

  final Duration latency;
  final List<AuditEvent> _events;

  @override
  Future<Result<List<AuditEvent>>> getHistory({
    String? businessId,
    DateTime? from,
    DateTime? to,
    int page = 1,
    int size = 30,
  }) async {
    await Future<void>.delayed(latency);
    final businesses = {
      for (final task in seedTasks()) task.id: task.businessId,
    };
    final matching = [
      for (final event in _events)
        if ((businessId == null || businesses[event.taskId] == businessId) &&
            (from == null || !event.at.isBefore(_startOf(from))) &&
            (to == null || event.at.isBefore(_startOf(to).add(_day))))
          event,
    ]..sort((a, b) => b.rev.compareTo(a.rev));
    final start = (page - 1) * size;
    if (start >= matching.length) return const Result.ok([]);
    final end = (start + size).clamp(0, matching.length);
    return Result.ok(matching.sublist(start, end));
  }

  @override
  Future<Result<Uint8List>> exportReport({
    String? businessId,
    DateTime? from,
    DateTime? to,
  }) async {
    await Future<void>.delayed(latency);
    return Result.ok(ascii.encode(_blankPdf));
  }

  /// One empty A4 page: the real report is drawn by the server.
  static const _blankPdf =
      '%PDF-1.4\n'
      '1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n'
      '2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n'
      '3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 842 595]>>endobj\n'
      'trailer<</Root 1 0 R>>\n'
      '%%EOF\n';

  static const _day = Duration(days: 1);

  static DateTime _startOf(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}

/// The timeline of the seeded board, ending with a failed and a passed quiz.
List<AuditEvent> seedHistory() {
  final tasks = seedTasks();
  final now = DateTime.now();
  final events = <AuditEvent>[];
  var rev = 0;

  for (final task in tasks) {
    rev++;
    events.add(
      AuditEvent(
        id: 'task:$rev:${task.id}',
        rev: rev,
        at: task.createdAt ?? now,
        actor: 'Natália',
        taskId: task.id,
        taskName: task.name,
        businessName: task.businessName,
        status: TaskStatus.pending,
        action: AuditAction.created,
        description: 'criou a tarefa',
      ),
    );
  }

  final first = tasks.first;
  AuditEvent step(
    AuditAction action,
    String description,
    TaskStatus status,
    Duration ago, {
    String actor = 'Carlos',
    int? score,
    bool quiz = false,
  }) {
    rev++;
    return AuditEvent(
      id: quiz ? 'quiz:attempt-$rev' : 'task:$rev:${first.id}',
      rev: rev,
      at: now.subtract(ago),
      actor: actor,
      taskId: first.id,
      taskName: first.name,
      businessName: first.businessName,
      status: status,
      action: action,
      description: description,
      score: score,
    );
  }

  events.addAll([
    step(
      AuditAction.assigned,
      'atribuiu a tarefa à fila Suporte',
      TaskStatus.pending,
      const Duration(days: 2),
      actor: 'Natália',
    ),
    step(
      AuditAction.quizFailed,
      'respondeu o questionário e acertou 2 de 4 (50%): reprovado',
      TaskStatus.inTraining,
      const Duration(days: 1, hours: 3),
      score: 50,
      quiz: true,
    ),
    step(
      AuditAction.moved,
      'moveu para Em Treinamento',
      TaskStatus.inTraining,
      const Duration(days: 1, hours: 3),
    ),
    step(
      AuditAction.quizPassed,
      'respondeu o questionário e acertou 4 de 4 (100%): aprovado',
      TaskStatus.inTraining,
      const Duration(hours: 2),
      actor: 'Marina',
      score: 100,
      quiz: true,
    ),
  ]);
  return events;
}
