import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/task/task_repository_remote.dart';
import 'package:training/data/services/api/task_api_service.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/assignment.dart';
import 'package:training/domain/models/quiz.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

Map<String, dynamic> taskJson({Map<String, dynamic>? assignee}) => {
  'id': 'task-1',
  'name': 'Uso do Kanban',
  'responsible': 'Carlos',
  'businessId': 'b1',
  'business': 'Distribuidora Norte',
  'step': '0::Mover cards',
  'department': 'Suporte',
  'status': 'em treinamento',
  'createdAt': '2026-04-04T11:03:56',
  'completeAt': null,
  'assignee': assignee,
  'quizQuestionCount': 4,
  'progress': {'assigned': 5, 'completed': 2, 'inProgress': 1},
};

const quiz = QuizDraft(
  questions: [
    QuestionDraft(
      statement: '  Onde fica o cadastro?  ',
      options: [
        OptionDraft(text: 'No menu', correct: true),
        OptionDraft(text: 'Na busca'),
      ],
    ),
  ],
);

void main() {
  ({TaskRepositoryRemote repository, FakeHttpAdapter adapter}) build(
    FakeResponse Function(RequestOptions) handler,
  ) {
    final adapter = FakeHttpAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
      ..httpClientAdapter = adapter;
    return (
      repository: TaskRepositoryRemote(api: TaskApiService(dio)),
      adapter: adapter,
    );
  }

  Map<String, dynamic> bodyOf(RequestOptions request) =>
      (request.data is String
              ? jsonDecode(request.data as String)
              : jsonDecode(jsonEncode(request.data)))
          as Map<String, dynamic>;

  test('a task carries its assignee, quiz size and progress', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(200, [
        taskJson(assignee: {'type': 'QUEUE', 'id': 'q1', 'name': 'Suporte'}),
      ]),
    );

    final task = (await repository.getTasks()).valueOrNull!.single;

    expect(
      task.assignee,
      const TaskAssignee(type: AssigneeType.queue, id: 'q1', name: 'Suporte'),
    );
    expect(task.quizQuestionCount, 4);
    expect(
      task.progress,
      const TaskProgress(assigned: 5, completed: 2, inProgress: 1),
    );
  });

  test('a task from an older server still parses, with no assignee', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(200, [
        taskJson()
          ..remove('assignee')
          ..remove('quizQuestionCount')
          ..remove('progress'),
      ]),
    );

    final task = (await repository.getTasks()).valueOrNull!.single;

    expect(task.assignee, isNull);
    expect(task.hasQuiz, isFalse);
    expect(task.progress.assigned, 0);
  });

  test(
    'creating a task sends its assignee and quiz in the same POST',
    () async {
      final (:repository, :adapter) = build(
        (options) => FakeResponse(200, taskJson()),
      );

      await repository.create(
        const TaskDraft(
          name: 'Uso do Kanban',
          businessId: 'b1',
          queues: ['Suporte'],
          assignee: TaskAssignee(
            type: AssigneeType.queue,
            id: 'q1',
            name: 'Suporte',
          ),
          quiz: quiz,
        ),
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/task');
      final body = bodyOf(request);
      expect(body['assignee'], {
        'type': 'QUEUE',
        'personId': null,
        'departmentId': 'q1',
      });
      expect(body['quiz'], {
        'questions': [
          {
            'statement': 'Onde fica o cadastro?',
            'options': [
              {'text': 'No menu', 'correct': true},
              {'text': 'Na busca', 'correct': false},
            ],
          },
        ],
      });
    },
  );

  test('a task created without them leaves both out', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, taskJson()));

    await repository.create(
      const TaskDraft(name: 'Uso do Kanban', businessId: 'b1'),
    );

    final body = bodyOf(adapter.requests.single);
    expect(body.containsKey('assignee'), isFalse);
    expect(body.containsKey('quiz'), isFalse);
  });

  test('the full PUT never carries an assignee or a quiz', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, taskJson()));
    const task = Task(
      id: 'task-1',
      name: 'Uso do Kanban',
      status: TaskStatus.pending,
      businessId: 'b1',
      assignee: TaskAssignee(type: AssigneeType.user, id: 'p1'),
    );

    await repository.update(task);

    final body = bodyOf(adapter.requests.single);
    expect(body.containsKey('assignee'), isFalse);
    expect(body.containsKey('quiz'), isFalse);
  });

  test('assigning PUTs the target to /task/{id}/assignment', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(
        200,
        taskJson(assignee: {'type': 'USER', 'id': 'p1', 'name': 'Maria'}),
      ),
    );

    final result = await repository.assign(
      'task-1',
      const TaskAssignee(type: AssigneeType.user, id: 'p1'),
    );

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/task/task-1/assignment');
    expect(bodyOf(request), {
      'type': 'USER',
      'personId': 'p1',
      'departmentId': null,
    });
    expect((result as Ok<Task>).value.assignee?.name, 'Maria');
  });

  test('unassigning sends no type', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, taskJson()));

    await repository.assign('task-1', null);

    expect(bodyOf(adapter.requests.single)['type'], isNull);
  });

  test('saving a quiz keeps the task and updates its question count', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, {
        'taskId': 'task-1',
        'locked': false,
        'questions': [
          for (var i = 0; i < 3; i++)
            {'id': 'q$i', 'statement': 'P$i', 'options': <Object>[]},
        ],
      }),
    );
    const task = Task(
      id: 'task-1',
      name: 'Uso do Kanban',
      status: TaskStatus.pending,
    );

    final saved = (await repository.saveQuiz(task, quiz)).valueOrNull!;

    expect(adapter.requests.single.path, '/task/task-1/quiz');
    expect(adapter.requests.single.method, 'PUT');
    expect(saved.quizQuestionCount, 3);
    expect(saved.name, 'Uso do Kanban');
  });

  test('a quiz video travels trimmed, and no video is left out', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, {
        'taskId': 'task-1',
        'locked': false,
        'questions': <Object>[],
      }),
    );
    const task = Task(
      id: 'task-1',
      name: 'Uso do Kanban',
      status: TaskStatus.pending,
    );

    await repository.saveQuiz(
      task,
      quiz.copyWith(videoUrl: '  youtu.be/aqz-KE-bpKQ  '),
    );
    await repository.saveQuiz(task, quiz);
    await repository.saveQuiz(task, quiz.copyWith(videoUrl: '   '));

    expect(bodyOf(adapter.requests[0])['videoUrl'], 'youtu.be/aqz-KE-bpKQ');
    expect(bodyOf(adapter.requests[1]).containsKey('videoUrl'), isFalse);
    expect(bodyOf(adapter.requests[2]).containsKey('videoUrl'), isFalse);
  });

  test('creating a task sends its quiz video in the same POST', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, taskJson()));

    await repository.create(
      TaskDraft(
        name: 'Uso do Kanban',
        businessId: 'b1',
        quiz: quiz.copyWith(videoUrl: 'https://youtu.be/aqz-KE-bpKQ'),
      ),
    );

    final body = bodyOf(adapter.requests.single);
    expect(
      (body['quiz'] as Map<String, dynamic>)['videoUrl'],
      'https://youtu.be/aqz-KE-bpKQ',
    );
  });

  test('a locked quiz comes back as the server explained it', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(409, {
        'status': 'CONFLICT',
        'message':
            'Este questionário já foi respondido e não pode mais ser alterado.',
      }),
    );
    const task = Task(
      id: 'task-1',
      name: 'Uso do Kanban',
      status: TaskStatus.pending,
    );

    final result = await repository.saveQuiz(task, quiz);

    final error = (result as Error<Task>).error as ApiException;
    expect(error.statusCode, 409);
    expect(error.message, contains('já foi respondido'));
  });

  test(
    'the authored quiz marks the correct option and whether it is locked',
    () async {
      final (:repository, adapter: _) = build(
        (_) => FakeResponse(200, {
          'taskId': 'task-1',
          'locked': true,
          'videoUrl': 'https://www.youtube.com/watch?v=aqz-KE-bpKQ',
          'questions': [
            {
              'id': 'q1',
              'statement': 'Onde fica o cadastro?',
              'options': [
                {'id': 'o1', 'text': 'No menu', 'correct': true},
                {'id': 'o2', 'text': 'Na busca', 'correct': false},
              ],
            },
          ],
        }),
      );

      final authored = (await repository.getQuiz('task-1')).valueOrNull!;

      expect(authored.locked, isTrue);
      expect(
        authored.quiz.videoUrl,
        'https://www.youtube.com/watch?v=aqz-KE-bpKQ',
      );
      expect(authored.quiz.questions.single.options.map((o) => o.correct), [
        true,
        false,
      ]);
    },
  );

  test('progress lists each person, through a queue or directly', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, [
        {
          'assignmentId': 'a1',
          'personId': 'p1',
          'personName': 'Maria',
          'via': 'QUEUE',
          'department': 'Suporte',
          'status': 'concluido',
          'attempts': 2,
          'bestScore': 100,
          'lastAttemptAt': '2026-11-09T10:00:00',
          'completedAt': '2026-11-09T10:00:00',
        },
        {
          'assignmentId': 'a2',
          'personId': 'p2',
          'personName': 'Rui',
          'via': 'USER',
          'department': null,
          'status': 'em andamento',
          'attempts': 1,
          'bestScore': 50,
        },
      ]),
    );

    final rows = (await repository.getProgress('task-1')).valueOrNull!;

    expect(adapter.requests.single.path, '/task/task-1/assignments');
    expect(rows.first.queueName, 'Suporte');
    expect(rows.first.status, AssignmentStatus.completed);
    expect(rows.last.queueName, isNull);
    expect(rows.last.status, AssignmentStatus.inProgress);
  });
}
