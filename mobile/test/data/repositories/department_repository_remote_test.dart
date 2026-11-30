import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/department/department_repository_remote.dart';
import 'package:training/data/services/api/department_api_service.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/lookups.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

Map<String, dynamic> departmentJson({
  String id = 'd1',
  String name = 'Suporte',
}) => {'id': id, 'name': name, 'situation': 'pendente'};

void main() {
  ({DepartmentRepositoryRemote repository, FakeHttpAdapter adapter}) build(
    FakeResponse Function(RequestOptions) handler,
  ) {
    final adapter = FakeHttpAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
      ..httpClientAdapter = adapter;
    return (
      repository: DepartmentRepositoryRemote(api: DepartmentApiService(dio)),
      adapter: adapter,
    );
  }

  Map<String, dynamic> bodyOf(RequestOptions request) =>
      (request.data is String
              ? jsonDecode(request.data as String)
              : jsonDecode(jsonEncode(request.data)))
          as Map<String, dynamic>;

  test('reads GET /department by name, whatever the case', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, [
        departmentJson(id: 'd2', name: 'vendas'),
        departmentJson(),
        departmentJson(id: 'd3', name: 'Analista'),
      ]),
    );

    final list = (await repository.getDepartments()).valueOrNull!;

    expect(adapter.requests.single.path, '/department');
    expect(list.map((d) => d.name), ['Analista', 'Suporte', 'vendas']);
  });

  test('POST sends only the trimmed name', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, departmentJson(name: 'Vendas')),
    );

    final created = await repository.create(' Vendas ');

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/department');
    expect(bodyOf(request), {'name': 'Vendas'});
    expect(created.valueOrNull, const Department(id: 'd1', name: 'Vendas'));
  });

  test('PUT renames the queue with the id', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, departmentJson(name: 'Atendimento')),
    );

    final renamed = await repository.rename('d1', 'Atendimento');

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/department/d1');
    expect(bodyOf(request), {'name': 'Atendimento'});
    expect(renamed.valueOrNull!.name, 'Atendimento');
  });

  test('DELETE takes the empty body the server answers with', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, null));

    expect((await repository.delete('d1')).isOk, isTrue);

    expect(adapter.requests.single.method, 'DELETE');
    expect(adapter.requests.single.path, '/department/d1');
  });

  test('a queue in use is refused with the reason the server gave', () async {
    const reason =
        'A fila Suporte tem 1 tarefa atribuída a ela. Mude a atribuição antes '
        'de excluir a fila.';
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(409, {
        'status': 'CONFLICT',
        'message': reason,
        'timestamp': 'now',
      }),
    );

    final result = await repository.delete('d1');

    final error = (result as Error<void>).error as ApiException;
    expect(error.statusCode, 409);
    expect(error.message, reason);
  });

  test('a write without the role is a ForbiddenException', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(403, {
        'status': 'FORBIDDEN',
        'message': 'Apenas administradores podem fazer isso.',
        'timestamp': 'now',
      }),
    );

    final result = await repository.create('Vendas');

    expect((result as Error<Department>).error, isA<ForbiddenException>());
  });
}
