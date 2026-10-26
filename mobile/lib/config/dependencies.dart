import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../data/network/auth_interceptor.dart';
import '../data/network/dio_factory.dart';
import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/auth/auth_repository_mock.dart';
import '../data/repositories/system/backend_status_repository.dart';
import '../data/repositories/training/training_repository.dart';
import '../data/services/api/auth_api_service.dart';
import '../data/services/session_store.dart';

/// Service locator for the data layer.
///
/// get_it owns long-lived singletons (Dio, API services, repositories);
/// Riverpod owns UI state. ViewModels reach the data layer through the
/// providers in `config/providers.dart`, never through [getIt] directly, so
/// tests can override a repository without touching the locator.
final GetIt getIt = GetIt.instance;

/// Dio that carries the bearer token. Use this for every authenticated call.
const String authenticatedClient = 'authenticatedClient';

/// Dio without the auth interceptor, used for sign-in, token refresh and the
/// retry of a request that just got a 401 — a refresh must never recurse.
const String plainClient = 'plainClient';

Future<void> configureDependencies() async {
  getIt
    ..registerLazySingleton<SessionStore>(InMemorySessionStore.new)
    ..registerLazySingleton<Dio>(DioFactory.create, instanceName: plainClient)
    ..registerLazySingleton<AuthApiService>(
      () => AuthApiService(getIt<Dio>(instanceName: plainClient)),
    )
    // Mock until the app consumes the API: any username and password sign in.
    // Register AuthRepositoryRemote here again to sign in against the backend:
    //   () => AuthRepositoryRemote(
    //     api: getIt<AuthApiService>(),
    //     sessionStore: getIt<SessionStore>(),
    //   ),
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryMock(sessionStore: getIt<SessionStore>()),
    )
    ..registerLazySingleton<Dio>(
      () => DioFactory.create(
        interceptors: [
          AuthInterceptor(
            sessionStore: getIt<SessionStore>(),
            refresher: (token) => getIt<AuthRepository>().refresh(token),
            retryClient: getIt<Dio>(instanceName: plainClient),
          ),
        ],
      ),
      instanceName: authenticatedClient,
    )
    ..registerLazySingleton<BackendStatusRepository>(
      () =>
          BackendStatusRepositoryRemote(getIt<Dio>(instanceName: plainClient)),
    )
    // Mock until the backend exposes training endpoints
    ..registerLazySingleton<TrainingRepository>(TrainingRepositoryMock.new);

  // Register feature API services against `authenticatedClient` here, e.g.
  //   ..registerLazySingleton<TaskApiService>(
  //     () => TaskApiService(getIt<Dio>(instanceName: authenticatedClient)),
  //   );

  await getIt.allReady();
}

/// Tears the locator down. Call between widget tests so each starts clean.
Future<void> resetDependencies() async {
  if (getIt.isRegistered<SessionStore>()) {
    await getIt<SessionStore>().dispose();
  }
  await getIt.reset();
}
