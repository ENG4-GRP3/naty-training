import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/app_config.dart';
import 'package:training/config/dependencies.dart';
import 'package:training/data/network/auth_interceptor.dart';
import 'package:training/data/repositories/auth/auth_repository.dart';
import 'package:training/data/repositories/auth/forgot_password_repository.dart';
import 'package:training/data/repositories/auth/auth_repository_remote.dart';
import 'package:training/data/repositories/system/backend_status_repository.dart';
import 'package:training/data/services/session_store.dart';
import 'package:training/domain/models/session.dart';

void main() {
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await configureDependencies();
  });
  tearDown(resetDependencies);

  test('resolves the data layer', () {
    expect(getIt<SessionStore>(), isA<SecureSessionStore>());
    expect(getIt<AuthRepository>(), isA<AuthRepository>());
    expect(
      getIt<ForgotPasswordRepository>(),
      isA<ForgotPasswordRepositoryRemote>(),
    );
    expect(getIt<BackendStatusRepository>(), isA<BackendStatusRepository>());
  });

  test('signs in against the API unless USE_MOCKS is set', () {
    expect(AppConfig.useMocks, isFalse);
    expect(getIt<AuthRepository>(), isA<AuthRepositoryRemote>());
  });

  test('the session saved by the last launch is restored', () async {
    final session = Session(
      username: 'naty',
      accessToken: 'access',
      refreshToken: 'refresh',
      expiresAt: DateTime.utc(2099),
    );
    await getIt<SessionStore>().save(session);

    // What the next launch does
    await resetDependencies();
    await configureDependencies();

    expect(getIt<AuthRepository>().currentSession, session);
  });

  test('repositories are singletons', () {
    expect(getIt<AuthRepository>(), same(getIt<AuthRepository>()));
    expect(getIt<SessionStore>(), same(getIt<SessionStore>()));
  });

  test('both clients point at the configured API', () {
    for (final name in [authenticatedClient, plainClient]) {
      expect(
        getIt<Dio>(instanceName: name).options.baseUrl,
        AppConfig.apiBaseUrl,
        reason: name,
      );
    }
  });

  test('only the authenticated client carries AuthInterceptor', () {
    final authenticated = getIt<Dio>(instanceName: authenticatedClient);
    final plain = getIt<Dio>(instanceName: plainClient);

    expect(authenticated, isNot(same(plain)));
    expect(
      authenticated.interceptors.whereType<AuthInterceptor>(),
      hasLength(1),
    );
    expect(plain.interceptors.whereType<AuthInterceptor>(), isEmpty);
  });

  test('a refresh cannot recurse: the retry client has no AuthInterceptor', () {
    // AuthInterceptor replays failed requests through the plain client, so a
    // 401 during the replay must not re-enter the refresh path.
    expect(
      getIt<Dio>(
        instanceName: plainClient,
      ).interceptors.whereType<AuthInterceptor>(),
      isEmpty,
    );
  });
}
