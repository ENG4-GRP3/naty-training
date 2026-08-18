import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/network/auth_interceptor.dart';
import 'package:training/data/services/session_store.dart';
import 'package:training/domain/models/session.dart';

import '../../support/fake_http_adapter.dart';

Session sessionWith(String accessToken) => Session(
  username: 'naty',
  accessToken: accessToken,
  refreshToken: 'refresh-token',
  expiresAt: DateTime.now().add(const Duration(hours: 1)),
);

void main() {
  late InMemorySessionStore store;

  setUp(() => store = InMemorySessionStore());
  tearDown(() => store.dispose());

  /// Wires an authenticated Dio and the bare retry client over one adapter,
  /// mirroring how `configureDependencies` composes them.
  ({Dio dio, FakeHttpAdapter adapter, List<String> refreshCalls}) build({
    required FakeResponse Function(RequestOptions) handler,
    required Future<Session?> Function(String) refresher,
  }) {
    final adapter = FakeHttpAdapter(handler);
    final refreshCalls = <String>[];

    Dio client() =>
        Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
          ..httpClientAdapter = adapter;

    final retryClient = client();
    final dio = client()
      ..interceptors.add(
        AuthInterceptor(
          sessionStore: store,
          refresher: (token) {
            refreshCalls.add(token);
            return refresher(token);
          },
          retryClient: retryClient,
        ),
      );

    return (dio: dio, adapter: adapter, refreshCalls: refreshCalls);
  }

  test('attaches the bearer token when a session exists', () async {
    await store.save(sessionWith('token-1'));
    final (:dio, :adapter, refreshCalls: _) = build(
      handler: (_) => FakeResponse(200, {'ok': true}),
      refresher: (_) async => null,
    );

    await dio.get<dynamic>('/task');

    expect(adapter.requests.single.headers['Authorization'], 'Bearer token-1');
  });

  test('sends no Authorization header when signed out', () async {
    final (:dio, :adapter, refreshCalls: _) = build(
      handler: (_) => FakeResponse(200, {'ok': true}),
      refresher: (_) async => null,
    );

    await dio.get<dynamic>('/task');

    expect(
      adapter.requests.single.headers.containsKey('Authorization'),
      isFalse,
    );
  });

  test('a 401 triggers one refresh and replays the request', () async {
    await store.save(sessionWith('stale'));
    var served = 0;

    final (:dio, :adapter, :refreshCalls) = build(
      handler: (options) {
        served++;
        final authorized = options.headers['Authorization'] == 'Bearer fresh';
        return authorized
            ? FakeResponse(200, {'ok': true})
            : FakeResponse(401, {'error': 'expired'});
      },
      refresher: (token) async {
        final renewed = sessionWith('fresh');
        await store.save(renewed);
        return renewed;
      },
    );

    final response = await dio.get<dynamic>('/task');

    expect(response.statusCode, 200);
    expect(refreshCalls, ['refresh-token']);
    expect(served, 2);
    expect(adapter.requests.last.headers['Authorization'], 'Bearer fresh');
  });

  test('concurrent 401s share a single refresh', () async {
    await store.save(sessionWith('stale'));
    final gate = Completer<void>();

    final (:dio, adapter: _, :refreshCalls) = build(
      handler: (options) => options.headers['Authorization'] == 'Bearer fresh'
          ? FakeResponse(200, {'ok': true})
          : FakeResponse(401, {'error': 'expired'}),
      refresher: (token) async {
        await gate.future;
        final renewed = sessionWith('fresh');
        await store.save(renewed);
        return renewed;
      },
    );

    final responses = Future.wait([
      dio.get<dynamic>('/task'),
      dio.get<dynamic>('/step'),
      dio.get<dynamic>('/department'),
    ]);

    await Future<void>.delayed(Duration.zero);
    gate.complete();

    for (final response in await responses) {
      expect(response.statusCode, 200);
    }
    expect(refreshCalls, hasLength(1));
  });

  test('a failed refresh clears the session and surfaces the 401', () async {
    await store.save(sessionWith('stale'));

    final (:dio, adapter: _, :refreshCalls) = build(
      handler: (_) => FakeResponse(401, {'error': 'expired'}),
      refresher: (_) async => null,
    );

    await expectLater(
      dio.get<dynamic>('/task'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'statusCode',
          401,
        ),
      ),
    );
    expect(refreshCalls, hasLength(1));
    expect(store.session, isNull);
  });

  test('a replayed request that still 401s is not retried again', () async {
    await store.save(sessionWith('stale'));
    var served = 0;

    final (:dio, adapter: _, :refreshCalls) = build(
      handler: (_) {
        served++;
        return FakeResponse(401, {'error': 'expired'});
      },
      refresher: (_) async {
        final renewed = sessionWith('also-stale');
        await store.save(renewed);
        return renewed;
      },
    );

    await expectLater(dio.get<dynamic>('/task'), throwsA(isA<DioException>()));

    // Original + one replay, and exactly one refresh — no loop.
    expect(served, 2);
    expect(refreshCalls, hasLength(1));
  });

  test('a non-401 error passes through untouched', () async {
    await store.save(sessionWith('token-1'));

    final (:dio, adapter: _, :refreshCalls) = build(
      handler: (_) => FakeResponse(500, {'error': 'boom'}),
      refresher: (_) async => null,
    );

    await expectLater(dio.get<dynamic>('/task'), throwsA(isA<DioException>()));
    expect(refreshCalls, isEmpty);
    expect(store.session, isNotNull);
  });
}
