import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/task/task_repository_remote.dart';
import 'package:training/data/services/api/task_api_service.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

Map<String, dynamic> taskJson({
  String status = 'pendente',
  String step = '0::Mover cards|0::Ver histórico',
}) => {
  'id': 'task-1',
  'name': 'Uso do Kanban',
  'responsible': 'Carlos',
  'businessId': 'b1',
  'business': 'Distribuidora Norte',
  'step': step,
  'department': 'Suporte',
  'status': status,
  'createdAt': '2026-04-04T11:03:56',
  'completeAt': null,
};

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
              : request.data)
          as Map<String, dynamic>;

  test('lists the tasks GET /task returns', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, [taskJson(), taskJson(status: 'cancelado')]),
    );

    final result = await repository.getTasks();

    final tasks = (result as Ok<List<Task>>).value;
    expect(tasks.map((t) => t.status), [
      TaskStatus.pending,
      TaskStatus.cancelled,
    ]);
    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.path, '/task');
  });

  test('a step toggle PUTs the whole task with the step ticked', () async {
    final (:repository, :adapter) = build(
      (options) => FakeResponse(200, bodyOf(options)..['id'] = 'task-1'),
    );
    final task = (await build((_) => FakeResponse(200, [taskJson()]))
            .repository
            .getTasks())
        .valueOrNull!
        .single;

    final result = await repository.toggleStep(task, 0);

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/task/task-1');
    expect(bodyOf(request), containsPair('step', '1::Mover cards|0::Ver histórico'));
    // Fields the toggle did not touch are sent too: PUT replaces them all
    expect(bodyOf(request), containsPair('businessId', 'b1'));
    expect(bodyOf(request), containsPair('department', 'Suporte'));
    expect(result.isOk, isTrue);
  });

  test('a role failure surfaces as ForbiddenException', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(403, {
        'status': 'FORBIDDEN',
        'message': 'Acesso negado',
        'timestamp': '2026-10-26T10:00:00',
      }),
    );

    final result = await repository.delete('task-1');

    expect((result as Error<void>).error, isA<ForbiddenException>());
  });

  test('no connection surfaces as NetworkException', () async {
    final (:repository, adapter: _) = build((options) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'refused',
      );
    });

    final result = await repository.getTasks();

    expect((result as Error<List<Task>>).error, isA<NetworkException>());
  });

  test('a payload that does not match TaskResponse is not a crash', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(200, [
        {'id': 'task-1'},
      ]),
    );

    final result = await repository.getTasks();

    expect((result as Error<List<Task>>).error, isA<UnknownException>());
  });
}
