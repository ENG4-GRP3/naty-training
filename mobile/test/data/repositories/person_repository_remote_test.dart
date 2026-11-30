import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/person/person_repository.dart';
import 'package:training/data/services/api/person_api_service.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/person.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

Map<String, dynamic> personJson({
  String name = 'Maria',
  String role = 'COMMMON_USER',
}) => {
  'id': 'p1',
  'name': name,
  'email': 'maria@naty.com.br',
  'phone': '45999990000',
  'active': 'ativo',
  'role': role,
  'departments': [
    {'id': 'd2', 'name': 'Suporte', 'situation': 'pendente'},
    {'id': 'd1', 'name': 'Analista', 'situation': 'pendente'},
  ],
};

void main() {
  ({PersonRepositoryRemote repository, FakeHttpAdapter adapter}) build(
    FakeResponse Function(RequestOptions) handler,
  ) {
    final adapter = FakeHttpAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
      ..httpClientAdapter = adapter;
    return (
      repository: PersonRepositoryRemote(api: PersonApiService(dio)),
      adapter: adapter,
    );
  }

  Map<String, dynamic> bodyOf(RequestOptions request) =>
      (request.data is String
              ? jsonDecode(request.data as String)
              : jsonDecode(jsonEncode(request.data)))
          as Map<String, dynamic>;

  test('reads role and queues from GET /person, sorted by name', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, [
        personJson(name: 'Rui', role: 'ADMIN'),
        personJson(),
        {'id': 'p3', 'name': 'antigo', 'active': 'inativo'},
      ]),
    );

    final people = (await repository.getPeople()).valueOrNull!;

    expect(adapter.requests.single.path, '/person');
    expect(people.map((p) => p.name), ['antigo', 'Maria', 'Rui']);
    final maria = people[1];
    // The misspelled authority is the common user
    expect(maria.role, UserRole.user);
    expect(maria.queues.map((q) => q.name), ['Analista', 'Suporte']);
    expect(people.last.role, UserRole.admin);
    expect(people.first.active, isFalse);
    expect(people.first.role, isNull);
  });

  test('creating sends the role and queues an admin chose', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, personJson()),
    );

    await repository.create(
      const PersonDraft(
        name: ' Maria ',
        email: 'Maria@Naty.com.br',
        phone: '45999990000',
        password: 'segredo1',
        role: UserRole.supervisor,
        queueIds: ['d1', 'd2'],
      ),
    );

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/person');
    expect(bodyOf(request), {
      'name': 'Maria',
      'email': 'maria@naty.com.br',
      'phone': '45999990000',
      'active': 'ativo',
      'password': 'segredo1',
      'role': 'SUPERVISOR',
      'departmentIds': ['d1', 'd2'],
    });
  });

  test('an edit by a non-admin leaves password, role and queues out', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, personJson()),
    );

    await repository.update(
      'p1',
      const PersonDraft(
        name: 'Maria',
        email: 'maria@naty.com.br',
        phone: '45999990000',
        active: false,
      ),
    );

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/person/p1');
    expect(bodyOf(request), {
      'name': 'Maria',
      'email': 'maria@naty.com.br',
      'phone': '45999990000',
      'active': 'inativo',
    });
  });

  test('a common user is sent with the stored spelling', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, personJson()),
    );

    await repository.update(
      'p1',
      const PersonDraft(
        name: 'Maria',
        email: 'maria@naty.com.br',
        phone: '45999990000',
        role: UserRole.user,
        queueIds: [],
      ),
    );

    final body = bodyOf(adapter.requests.single);
    expect(body['role'], 'COMMMON_USER');
    expect(body['departmentIds'], isEmpty);
  });

  test('deleting hits DELETE /person/{id}', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, null));

    final result = await repository.delete('p1');

    expect(result.isOk, isTrue);
    expect(adapter.requests.single.method, 'DELETE');
    expect(adapter.requests.single.path, '/person/p1');
  });

  test('a name already taken comes back as the server said', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(409, {
        'status': 'CONFLICT',
        'message': 'Já existe um usuário com o nome Maria',
      }),
    );

    final result = await repository.create(
      const PersonDraft(name: 'Maria', email: 'm@n.co', phone: '45999990000'),
    );

    final error = (result as Error<Person>).error as ApiException;
    expect(error.statusCode, 409);
    expect(error.message, 'Já existe um usuário com o nome Maria');
  });

  test('a role change by a non-admin is a ForbiddenException', () async {
    final (:repository, adapter: _) = build(
      (_) => FakeResponse(403, {
        'status': 'FORBIDDEN',
        'message': 'Apenas administradores podem fazer isso.',
      }),
    );

    final result = await repository.update(
      'p1',
      const PersonDraft(
        name: 'Maria',
        email: 'm@n.co',
        phone: '45999990000',
        role: UserRole.admin,
      ),
    );

    expect((result as Error<Person>).error, isA<ForbiddenException>());
  });
}
