import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/business/business_repository_remote.dart';
import 'package:training/data/services/api/business_api_service.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/business_model.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

Map<String, dynamic> businessJson({
  String id = 'b1',
  String name = 'Atlas',
  Object? createdAt = '2026-11-03T10:52:09',
}) => {
  'id': id,
  'name': name,
  'cnpj': '48055059000100',
  'phone': null,
  'email': null,
  'cep': '85900000',
  'address': 'Rua A, 1',
  'createdAt': createdAt,
  'situation': 'desativado',
  'tasks': [],
};

void main() {
  ({BusinessRepositoryRemote repository, FakeHttpAdapter adapter}) build(
    FakeResponse Function(RequestOptions) handler,
  ) {
    final adapter = FakeHttpAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
      ..httpClientAdapter = adapter;
    return (
      repository: BusinessRepositoryRemote(api: BusinessApiService(dio)),
      adapter: adapter,
    );
  }

  Map<String, dynamic> bodyOf(RequestOptions request) =>
      (request.data is String
              ? jsonDecode(request.data as String)
              : jsonDecode(jsonEncode(request.data)))
          as Map<String, dynamic>;

  test('reads GET /business by name, ignoring tasks and odd dates', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, [
        businessJson(id: 'b2', name: 'zeta', createdAt: [2026, 11, 3, 10, 0]),
        businessJson(name: 'Atlas'),
        businessJson(id: 'b3', name: 'Beta', createdAt: 'not a date'),
        businessJson(id: 'b4', name: 'Gama', createdAt: null),
      ]),
    );

    final list = (await repository.getBusinesses()).valueOrNull!;

    expect(adapter.requests.single.path, '/business');
    expect(list.map((b) => b.name), ['Atlas', 'Beta', 'Gama', 'zeta']);
    expect(list.first.situation, BusinessSituation.inactive);
    expect(list.first.createdAt, DateTime(2026, 11, 3, 10, 52, 9));
    expect(list[1].createdAt, isNull);
    expect(list.last.createdAt, DateTime(2026, 11, 3, 10));
  });

  test('POST sends the entity field names and leaves blanks out', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(200, businessJson()),
    );

    await repository.create(
      const BusinessDraft(
        name: ' Atlas ',
        cnpj: '48055059000100',
        situation: BusinessSituation.pending,
      ),
    );

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/business');
    expect(bodyOf(request), {
      'name': 'Atlas',
      'cnpj': '48055059000100',
      'situation': 'pendente',
    });
  });

  test(
    'PUT sends the whole company, clearing optional fields with ""',
    () async {
      final (:repository, :adapter) = build(
        (_) => FakeResponse(200, businessJson()),
      );

      await repository.update(
        'b1',
        const BusinessDraft(
          name: 'Atlas',
          cnpj: '48055059000100',
          cep: '85900000',
          address: 'Rua A, 1',
        ),
      );

      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/business/b1');
      expect(bodyOf(request), {
        'name': 'Atlas',
        'cnpj': '48055059000100',
        'situation': 'ativo',
        'phone': '',
        'email': '',
        'address': 'Rua A, 1',
        'cep': '85900000',
      });
    },
  );

  test(
    'DELETE hits /business/{id}; a 409 carries the server message',
    () async {
      final (:repository, :adapter) = build((request) {
        return request.method == 'DELETE'
            ? FakeResponse(409, {
                'status': 'CONFLICT',
                'message': 'Os dados conflitam com um registro existente',
                'timestamp': 'now',
              })
            : FakeResponse(200, null);
      });

      final result = await repository.delete('b1');

      expect(adapter.requests.single.path, '/business/b1');
      expect(result, isA<Error<void>>());
      final error = (result as Error<void>).error as ApiException;
      expect(error.statusCode, 409);
      expect(error.message, 'Os dados conflitam com um registro existente');
    },
  );
}
