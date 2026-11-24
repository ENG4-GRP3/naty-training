import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/assignment/assignment_repository_remote.dart';
import 'package:training/data/services/api/assignment_api_service.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/assignment.dart';
import 'package:training/domain/models/quiz.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  ({AssignmentRepositoryRemote repository, FakeHttpAdapter adapter}) build(
    FakeResponse Function(RequestOptions) handler,
  ) {
    final adapter = FakeHttpAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
      ..httpClientAdapter = adapter;
    return (
      repository: AssignmentRepositoryRemote(api: AssignmentApiService(dio)),
      adapter: adapter,
    );
  }

  test('lists my assignments from GET /user/me/assignments', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, [
        {
          'id': 'a1',
          'taskId': 't1',
          'taskName': 'Uso do Kanban',
          'businessId': 'b1',
          'business': 'Distribuidora Norte',
          'taskStatus': 'em treinamento',
          'status': 'em andamento',
          'attempts': 1,
          'bestScore': 50,
          'questionCount': 4,
          'assignedAt': '2026-11-08T09:00:00',
          'completedAt': null,
        },
      ]),
    );

    final mine = (await repository.getMine()).valueOrNull!;

    expect(adapter.requests.single.path, '/user/me/assignments');
    final assignment = mine.single;
    expect(assignment.taskStatus, TaskStatus.inTraining);
    expect(assignment.status, AssignmentStatus.inProgress);
    expect(assignment.bestScore, 50);
    expect(assignment.hasQuiz, isTrue);
    expect(assignment.businessName, 'Distribuidora Norte');
  });

  test('reads the quiz to answer, which has no correct flags', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, {
        'assignmentId': 'a1',
        'taskId': 't1',
        'taskName': 'Uso do Kanban',
        'status': 'pendente',
        'attempts': 0,
        'bestScore': null,
        'passPercent': 70,
        'questions': [
          {
            'id': 'q1',
            'statement': 'Onde fica o cadastro?',
            'options': [
              {'id': 'o1', 'text': 'No menu'},
              {'id': 'o2', 'text': 'Na busca'},
            ],
          },
        ],
        'videoUrl': 'https://www.youtube.com/watch?v=aqz-KE-bpKQ',
      }),
    );

    final quiz = (await repository.getQuiz('a1')).valueOrNull!;
    expect(quiz.videoId, 'aqz-KE-bpKQ');

    expect(adapter.requests.single.path, '/user/me/assignments/a1/quiz');
    expect(quiz.status, AssignmentStatus.pending);
    expect(quiz.passPercent, 70);
    expect(quiz.questions.single.options.map((o) => o.text), [
      'No menu',
      'Na busca',
    ]);
  });

  test(
    'an attempt POSTs one answer per question and reads the grade',
    () async {
      final (:repository, :adapter) = build(
        (_) => FakeResponse(200, {
          'attemptId': 'x1',
          'correct': 3,
          'total': 4,
          'score': 75,
          'passed': true,
          'passPercent': 70,
          'results': [
            {'questionId': 'q1', 'correct': true},
            {'questionId': 'q2', 'correct': false},
          ],
          'assignmentStatus': 'concluido',
          'taskStatus': 'concluido',
        }),
      );

      final result = await repository.submit('a1', {'q1': 'o1', 'q2': 'o4'});

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/user/me/assignments/a1/attempts');
      final body =
          (request.data is String
                  ? jsonDecode(request.data as String)
                  : jsonDecode(jsonEncode(request.data)))
              as Map<String, dynamic>;
      expect(body['answers'], [
        {'questionId': 'q1', 'optionId': 'o1'},
        {'questionId': 'q2', 'optionId': 'o4'},
      ]);

      final graded = (result as Ok<QuizResult>).value;
      expect(graded.passed, isTrue);
      expect(graded.score, 75);
      expect(graded.correctByQuestion, {'q1': true, 'q2': false});
      expect(graded.assignmentStatus, AssignmentStatus.completed);
      expect(graded.taskStatus, TaskStatus.trained);
    },
  );

  test("someone else's assignment surfaces as ForbiddenException", () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(403, {
        'status': 'FORBIDDEN',
        'message': 'Esta tarefa não foi atribuída a você.',
      }),
    );

    final result = await repository.getQuiz('a1');

    expect((result as Error<Quiz>).error, isA<ForbiddenException>());
  });

  test('answering after passing comes back with the server message', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(409, {
        'status': 'CONFLICT',
        'message': 'Você já foi aprovado neste questionário.',
      }),
    );

    final result = await repository.submit('a1', {'q1': 'o1'});

    final error = (result as Error<QuizResult>).error as ApiException;
    expect(error.statusCode, 409);
    expect(error.message, 'Você já foi aprovado neste questionário.');
  });
}
