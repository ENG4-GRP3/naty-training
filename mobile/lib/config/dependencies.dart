import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../data/network/auth_interceptor.dart';
import '../data/network/dio_factory.dart';
import '../data/repositories/assignment/assignment_repository.dart';
import '../data/repositories/assignment/assignment_repository_mock.dart';
import '../data/repositories/assignment/assignment_repository_remote.dart';
import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/auth/forgot_password_repository.dart';
import '../data/repositories/business/business_repository.dart';
import '../data/repositories/business/business_repository_mock.dart';
import '../data/repositories/business/business_repository_remote.dart';
import '../data/repositories/auth/auth_repository_mock.dart';
import '../data/repositories/auth/auth_repository_remote.dart';
import '../data/repositories/department/department_repository.dart';
import '../data/repositories/department/department_repository_mock.dart';
import '../data/repositories/department/department_repository_remote.dart';
import '../data/repositories/history/history_repository.dart';
import '../data/repositories/history/history_repository_mock.dart';
import '../data/repositories/lookup/lookup_repository.dart';
import '../data/repositories/me/me_repository.dart';
import '../data/repositories/person/person_repository.dart';
import '../data/repositories/person/person_repository_mock.dart';
import '../data/repositories/settings/settings_repository.dart';
import '../data/repositories/system/backend_status_repository.dart';
import '../data/repositories/task/task_repository.dart';
import '../data/repositories/task/task_repository_mock.dart';
import '../data/repositories/task/task_repository_remote.dart';
import '../data/services/api/assignment_api_service.dart';
import '../data/services/api/auth_api_service.dart';
import '../data/services/api/business_api_service.dart';
import '../data/services/api/department_api_service.dart';
import '../data/services/api/forgot_password_api_service.dart';
import '../data/services/api/history_api_service.dart';
import '../data/services/api/lookup_api_service.dart';
import '../data/services/api/me_api_service.dart';
import '../data/services/api/person_api_service.dart';
import '../data/services/api/task_api_service.dart';
import '../data/services/google_identity_service.dart';
import '../data/services/session_store.dart';
import 'app_config.dart';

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
    // Async so the session saved by the last launch is loaded before anything
    // asks whether the user is signed in; `allReady` below waits for it
    ..registerSingletonAsync<SessionStore>(() async {
      final store = SecureSessionStore();
      await store.restore();
      return store;
    })
    // Loaded before the first frame, so the app never flashes the wrong theme
    ..registerSingletonAsync<SettingsRepository>(() async {
      final settings = SettingsRepositoryLocal();
      await settings.restore();
      return settings;
    })
    ..registerLazySingleton<Dio>(DioFactory.create, instanceName: plainClient)
    ..registerLazySingleton<AuthApiService>(
      () => AuthApiService(getIt<Dio>(instanceName: plainClient)),
    )
    ..registerLazySingleton<GoogleIdentityService>(
      () => GoogleSignInIdentityService(
        serverClientId: AppConfig.googleServerClientId,
        iosClientId: AppConfig.googleIosClientId.isEmpty
            ? null
            : AppConfig.googleIosClientId,
      ),
    )
    ..registerLazySingleton<ForgotPasswordApiService>(
      () => ForgotPasswordApiService(getIt<Dio>(instanceName: plainClient)),
    )
    ..registerLazySingleton<ForgotPasswordRepository>(
      () => ForgotPasswordRepositoryRemote(
        api: getIt<ForgotPasswordApiService>(),
      ),
    )
    // USE_MOCKS=true signs in with any username and password, offline
    ..registerLazySingleton<AuthRepository>(
      () => AppConfig.useMocks
          ? AuthRepositoryMock(sessionStore: getIt<SessionStore>())
          : AuthRepositoryRemote(
              api: getIt<AuthApiService>(),
              googleIdentityService: getIt<GoogleIdentityService>(),
              sessionStore: getIt<SessionStore>(),
            ),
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
    // Feature API services go through `authenticatedClient`
    ..registerLazySingleton<TaskApiService>(
      () => TaskApiService(getIt<Dio>(instanceName: authenticatedClient)),
    )
    ..registerLazySingleton<LookupApiService>(
      () => LookupApiService(getIt<Dio>(instanceName: authenticatedClient)),
    )
    ..registerLazySingleton<MeApiService>(
      () => MeApiService(getIt<Dio>(instanceName: authenticatedClient)),
    )
    ..registerLazySingleton<AssignmentApiService>(
      () => AssignmentApiService(getIt<Dio>(instanceName: authenticatedClient)),
    )
    ..registerLazySingleton<PersonApiService>(
      () => PersonApiService(getIt<Dio>(instanceName: authenticatedClient)),
    )
    ..registerLazySingleton<HistoryApiService>(
      () => HistoryApiService(getIt<Dio>(instanceName: authenticatedClient)),
    )
    ..registerLazySingleton<BusinessApiService>(
      () => BusinessApiService(getIt<Dio>(instanceName: authenticatedClient)),
    )
    ..registerLazySingleton<DepartmentApiService>(
      () => DepartmentApiService(getIt<Dio>(instanceName: authenticatedClient)),
    )
    ..registerLazySingleton<MeRepository>(
      () => AppConfig.useMocks
          ? MeRepositoryMock(sessionStore: getIt<SessionStore>())
          : MeRepositoryRemote(api: getIt<MeApiService>()),
    )
    ..registerLazySingleton<TaskRepository>(
      () => AppConfig.useMocks
          ? TaskRepositoryMock()
          : TaskRepositoryRemote(api: getIt<TaskApiService>()),
    )
    ..registerLazySingleton<LookupRepository>(
      () => AppConfig.useMocks
          ? LookupRepositoryMock()
          : LookupRepositoryRemote(api: getIt<LookupApiService>()),
    )
    ..registerLazySingleton<AssignmentRepository>(
      () => AppConfig.useMocks
          ? AssignmentRepositoryMock()
          : AssignmentRepositoryRemote(api: getIt<AssignmentApiService>()),
    )
    ..registerLazySingleton<PersonRepository>(
      () => AppConfig.useMocks
          ? PersonRepositoryMock()
          : PersonRepositoryRemote(api: getIt<PersonApiService>()),
    )
    ..registerLazySingleton<HistoryRepository>(
      () => AppConfig.useMocks
          ? HistoryRepositoryMock()
          : HistoryRepositoryRemote(api: getIt<HistoryApiService>()),
    )
    ..registerLazySingleton<BusinessRepository>(
      () => AppConfig.useMocks
          ? BusinessRepositoryMock()
          : BusinessRepositoryRemote(api: getIt<BusinessApiService>()),
    )
    ..registerLazySingleton<DepartmentRepository>(
      () => AppConfig.useMocks
          ? DepartmentRepositoryMock()
          : DepartmentRepositoryRemote(api: getIt<DepartmentApiService>()),
    );

  await getIt.allReady();
}

/// Tears the locator down. Call between widget tests so each starts clean.
Future<void> resetDependencies() async {
  if (getIt.isRegistered<SessionStore>()) {
    await getIt<SessionStore>().dispose();
  }
  await getIt.reset();
}
