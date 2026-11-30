import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/history/history_repository.dart';
import 'package:training/data/services/api/history_api_service.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/audit_event.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  ({HistoryRepositoryRemote repository, FakeHttpAdapter adapter}) build(
    FakeResponse Function(RequestOptions) handler,
  ) {
    final adapter = FakeHttpAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
      ..httpClientAdapter = adapter;
    return (
      repository: HistoryRepositoryRemote(api: HistoryApiService(dio)),
      adapter: adapter,
    );
  }

  test('reads task and quiz events from GET /history', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, [
        {
          'id': 'quiz:a1',
          'rev': 12,
          'at': '2026-11-09T15:49:28.638',
          'actor': 'Maria',
          'taskId': 't1',
          'taskName': 'Uso do Kanban',
          'businessId': 'b1',
          'business': 'Distribuidora Norte',
          'department': 'Suporte',
          'status': 'concluido',
          'action': 'QUIZ_PASSED',
          'description':
              'respondeu o questionário e acertou 4 de 4 (100%): aprovado',
          'score': 100,
        },
        {
          'id': 'task:12:t1',
          'rev': 12,
          'at': '2026-11-09T15:49:28.638',
          'actor': 'Maria',
          'taskId': 't1',
          'taskName': 'Uso do Kanban',
          'status': 'concluido',
          'action': 'MOVED',
          'description': 'moveu para Concluído',
          'score': null,
        },
      ]),
    );

    final events = (await repository.getHistory()).valueOrNull!;

    expect(adapter.requests.single.path, '/history');
    final quiz = events.first;
    expect(quiz.action, AuditAction.quizPassed);
    expect(quiz.isQuiz, isTrue);
    expect(quiz.score, 100);
    expect(quiz.status, TaskStatus.trained);
    expect(quiz.businessName, 'Distribuidora Norte');
    expect(quiz.at, DateTime(2026, 11, 9, 15, 49, 28, 638));
    // Same revision, still two distinct events
    expect(events.last.id, isNot(quiz.id));
    expect(events.last.action, AuditAction.moved);
  });

  test('filters and pages travel as query parameters', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, <Object>[]));

    await repository.getHistory(
      businessId: 'b1',
      from: DateTime(2026, 11, 1),
      to: DateTime(2026, 11, 9, 18),
      page: 2,
      size: 30,
    );

    expect(adapter.requests.single.queryParameters, {
      'businessId': 'b1',
      'from': '2026-11-01',
      'to': '2026-11-09',
      'page': 2,
      'size': 30,
    });
  });

  test('without filters only the page is sent', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, <Object>[]));

    await repository.getHistory();

    expect(adapter.requests.single.queryParameters, {'page': 1, 'size': 30});
  });

  test(
    'an event from an older server, or an unknown action, still reads',
    () async {
      final (:repository, adapter: _) = build(
        (_) => FakeResponse(200, [
          {
            'rev': 3,
            'at': '2026-11-01T08:00:00',
            'actor': null,
            'taskId': 't9',
            'action': 'SOMETHING_NEW',
          },
        ]),
      );

      final event = (await repository.getHistory()).valueOrNull!.single;

      expect(event.id, 'rev:3:t9');
      expect(event.actor, 'system');
      expect(event.action, AuditAction.unknown);
      expect(event.status, isNull);
    },
  );

  group('exportReport', () {
    final pdf = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0, 0xFF, 0xE7]);

    test('returns the bytes of GET /history/report untouched', () async {
      final (:repository, :adapter) = build(
        (_) => FakeResponse.binary(200, pdf, contentType: 'application/pdf'),
      );

      final bytes = (await repository.exportReport(
        businessId: 'b1',
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 9, 18),
      )).valueOrNull!;

      expect(bytes, pdf);
      // Nothing else in the buffer: share_plus sends all of it on the web
      expect(bytes.buffer.lengthInBytes, pdf.length);
      expect(adapter.requests.single.path, '/history/report');
      expect(adapter.requests.single.queryParameters, {
        'businessId': 'b1',
        'from': '2026-11-01',
        'to': '2026-11-09',
      });
    });

    test('without filters nothing is sent', () async {
      final (:repository, :adapter) = build(
        (_) => FakeResponse.binary(200, pdf, contentType: 'application/pdf'),
      );

      await repository.exportReport();

      expect(adapter.requests.single.queryParameters, isEmpty);
    });

    test("keeps the server's reason, though it arrives as bytes", () async {
      final (:repository, adapter: _) = build(
        (_) => FakeResponse(400, {
          'status': 'BAD_REQUEST',
          'message': 'São 6000 eventos. Escolha um período menor.',
          'timestamp': '2026-11-30T10:00:00',
        }),
      );

      final error = (await repository.exportReport() as Error).error;

      expect(error, isA<ApiException>());
      expect(
        (error as ApiException).message,
        'São 6000 eventos. Escolha um período menor.',
      );
    });

    test('an error that is not JSON still reads as a failure', () async {
      final (:repository, adapter: _) = build(
        (_) => FakeResponse(502, '<html>Bad Gateway</html>'),
      );

      final error = (await repository.exportReport() as Error).error;

      expect((error as ApiException).statusCode, 502);
    });
  });
}
