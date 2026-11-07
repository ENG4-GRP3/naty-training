import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/auth/auth_repository_remote.dart';
import 'package:training/data/services/api/auth_api_service.dart';
import 'package:training/data/services/google_identity_service.dart';
import 'package:training/data/services/session_store.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/session.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/utils/result.dart';

import '../../support/fake_http_adapter.dart';

class _FakeGoogleIdentityService implements GoogleIdentityService {
  String? credential = 'google-id-token';
  int authenticateCount = 0;

  @override
  bool get isConfigured => true;

  @override
  Future<void> initialize() async {}

  @override
  Stream<String> get webIdTokens => const Stream.empty();

  @override
  Future<String?> authenticate() async {
    authenticateCount++;
    return credential;
  }
}

String jwtWithRoles(List<String> roles) {
  String segment(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${segment({'alg': 'HS256'})}.${segment({'sub': 'naty', 'roles': roles})}.signature';
}

Map<String, dynamic> tokenPayload({
  List<String> roles = const ['ADMIN'],
  String expiration = '2099-01-01T00:00:00.000+00:00',
}) {
  return {
    'username': 'naty',
    'authenticated': true,
    'created': '2026-01-01T00:00:00.000+00:00',
    'expiration': expiration,
    'accessToken': jwtWithRoles(roles),
    'refreshToken': jwtWithRoles(roles),
  };
}

void main() {
  late InMemorySessionStore store;

  setUp(() => store = InMemorySessionStore());
  tearDown(() => store.dispose());

  ({
    AuthRepositoryRemote repository,
    FakeHttpAdapter adapter,
    _FakeGoogleIdentityService googleIdentityService,
  })
  build(FakeResponse Function(RequestOptions) handler) {
    final adapter = FakeHttpAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
      ..httpClientAdapter = adapter;
    final googleIdentityService = _FakeGoogleIdentityService();
    return (
      repository: AuthRepositoryRemote(
        api: AuthApiService(dio),
        googleIdentityService: googleIdentityService,
        sessionStore: store,
      ),
      adapter: adapter,
      googleIdentityService: googleIdentityService,
    );
  }

  test('a successful sign-in stores the session and decodes roles', () async {
    final (:repository, :adapter, googleIdentityService: _) = build(
      (_) => FakeResponse(200, tokenPayload(roles: ['ADMIN'])),
    );

    final result = await repository.signIn(
      username: 'naty',
      password: 'secret',
    );

    expect(result, isA<Ok<Session>>());
    final session = (result as Ok<Session>).value;
    expect(session.username, 'naty');
    expect(session.roles, {UserRole.admin});
    expect(session.effectiveRole, UserRole.admin);
    expect(store.session, session);
    expect(repository.isAuthenticated, isTrue);

    // The DTO must reach the wire as JSON, not as a Dart object.
    expect(adapter.requests.single.path, '/auth/signin');
    expect(adapter.requests.single.data, {
      'username': 'naty',
      'password': 'secret',
    });
  });

  test('AuthController answers 403 for bad credentials', () async {
    final (:repository, adapter: _, googleIdentityService: _) = build(
      (_) => FakeResponse(403, 'Invalid client request!'),
    );

    final result = await repository.signIn(username: 'naty', password: 'wrong');

    expect(result, isA<Error<Session>>());
    expect((result as Error<Session>).error, isA<UnauthorizedException>());
    expect(store.session, isNull);
  });

  test(
    'Google sign-in sends its ID token and stores the returned session',
    () async {
      final (:repository, :adapter, :googleIdentityService) = build(
        (_) => FakeResponse(200, tokenPayload(roles: ['COMMMON_USER'])),
      );

      final result = await repository.signInWithGoogle();

      expect(result, isA<Ok<Session?>>());
      final session = (result as Ok<Session?>).value!;
      expect(session.username, 'naty');
      expect(session.roles, {UserRole.user});
      expect(store.session, session);
      expect(googleIdentityService.authenticateCount, 1);
      expect(adapter.requests.single.path, '/auth/google');
      expect(adapter.requests.single.data, {'credential': 'google-id-token'});
    },
  );

  test('web Google sign-in exchanges the provided ID token', () async {
    final (:repository, :adapter, :googleIdentityService) = build(
      (_) => FakeResponse(200, tokenPayload()),
    );

    final result = await repository.signInWithGoogle(
      idToken: 'web-google-id-token',
    );

    expect(result, isA<Ok<Session?>>());
    expect(googleIdentityService.authenticateCount, 0);
    expect(adapter.requests.single.path, '/auth/google');
    expect(adapter.requests.single.data, {'credential': 'web-google-id-token'});
  });

  test(
    'cancelling Google sign-in does not call the API or save a session',
    () async {
      final (:repository, :adapter, :googleIdentityService) = build(
        (_) =>
            throw StateError('The API must not be called after cancellation'),
      );
      googleIdentityService.credential = null;

      final result = await repository.signInWithGoogle();

      expect(result, const Result<Session?>.ok(null));
      expect(googleIdentityService.authenticateCount, 1);
      expect(adapter.requests, isEmpty);
      expect(store.session, isNull);
    },
  );

  test('a transport failure maps to NetworkException', () async {
    final (:repository, adapter: _, googleIdentityService: _) = build((
      options,
    ) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'refused',
      );
    });

    final result = await repository.signIn(
      username: 'naty',
      password: 'secret',
    );

    expect((result as Error<Session>).error, isA<NetworkException>());
  });

  test('a server error keeps the status code', () async {
    final (:repository, adapter: _, googleIdentityService: _) = build(
      (_) => FakeResponse(500, 'boom'),
    );

    final result = await repository.signIn(
      username: 'naty',
      password: 'secret',
    );

    final error = (result as Error<Session>).error;
    expect(error, isA<ApiException>());
    expect((error as ApiException).statusCode, 500);
  });

  test('refresh replaces the stored session', () async {
    final (:repository, adapter: _, googleIdentityService: _) = build(
      (_) => FakeResponse(200, tokenPayload(roles: ['SUPERVISOR'])),
    );

    final session = await repository.refresh('old-refresh-token');

    expect(session, isNotNull);
    expect(session!.roles, {UserRole.supervisor});
    expect(store.session, session);
  });

  test('a rejected refresh yields null rather than throwing', () async {
    final (:repository, adapter: _, googleIdentityService: _) = build(
      (_) => FakeResponse(403, 'nope'),
    );

    expect(await repository.refresh('expired'), isNull);
  });

  test('signOut clears the session and notifies listeners', () async {
    final (:repository, adapter: _, googleIdentityService: _) = build(
      (_) => FakeResponse(200, tokenPayload()),
    );

    await repository.signIn(username: 'naty', password: 'secret');
    expectLater(repository.sessionChanges, emits(isNull));

    await repository.signOut();
    expect(repository.isAuthenticated, isFalse);
  });
}
