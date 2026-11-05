import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/me/me_repository.dart';
import 'package:training/data/services/api/me_api_service.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/profile.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  ({MeRepositoryRemote repository, FakeHttpAdapter adapter}) build(
    FakeResponse Function(RequestOptions) handler,
  ) {
    final adapter = FakeHttpAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
      ..httpClientAdapter = adapter;
    return (
      repository: MeRepositoryRemote(api: MeApiService(dio)),
      adapter: adapter,
    );
  }

  Object? bodyOf(RequestOptions request) => request.data is String
      ? jsonDecode(request.data as String)
      : request.data;

  // Shape of com.naty.training.dto.MeResponse
  final me = {
    'id': '0b3e',
    'username': 'natalia',
    'name': 'Natália Hang',
    'email': null,
    'phone': '45999991234',
    'active': 'inativo',
    'role': 'COMMMON_USER',
  };

  test('GET /user/me becomes a Profile', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, me));

    final profile = (await repository.getProfile() as Ok<Profile>).value;

    expect(adapter.requests.single.path, '/user/me');
    expect(profile.username, 'natalia');
    expect(profile.firstName, 'Natália');
    expect(profile.email, isNull);
    expect(profile.active, isFalse);
    expect(profile.role, UserRole.user);
  });

  test('saving sends name, email and phone to PUT /user/me', () async {
    final (:repository, :adapter) = build((_) => FakeResponse(200, me));

    await repository.updateProfile(
      name: 'Natália Hang',
      email: '',
      phone: '45999991234',
    );

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(bodyOf(request), {
      'name': 'Natália Hang',
      'email': '',
      'phone': '45999991234',
    });
  });

  test('a refused password change carries the server reason', () async {
    final (:repository, :adapter) = build(
      (_) => FakeResponse(400, {
        'status': 'BAD_REQUEST',
        'message': 'Senha atual incorreta',
        'timestamp': '2026-10-27T10:00:00',
      }),
    );

    final result = await repository.changePassword(
      currentPassword: 'errada',
      newPassword: 'novaSenha123',
    );

    expect(adapter.requests.single.path, '/user/me/password');
    expect(bodyOf(adapter.requests.single), {
      'currentPassword': 'errada',
      'newPassword': 'novaSenha123',
    });
    final error = (result as Error<void>).error as ApiException;
    expect(error.statusCode, 400);
    expect(error.message, 'Senha atual incorreta');
  });

  test('an accepted password change answers 204 with no body', () async {
    final (:repository, adapter: _) = build((_) => FakeResponse(204, ''));

    final result = await repository.changePassword(
      currentPassword: 'senhaAtual1',
      newPassword: 'novaSenha123',
    );

    expect(result.isOk, isTrue);
  });
}
