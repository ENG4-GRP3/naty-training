import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/assignment/assignment_repository.dart';
import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/auth/forgot_password_repository.dart';
import '../data/repositories/business/business_repository.dart';
import '../data/repositories/department/department_repository.dart';
import '../data/repositories/history/history_repository.dart';
import '../data/repositories/person/person_repository.dart';
import '../data/repositories/lookup/lookup_repository.dart';
import '../data/repositories/me/me_repository.dart';
import '../data/repositories/settings/settings_repository.dart';
import '../data/repositories/system/backend_status_repository.dart';
import '../data/repositories/task/task_repository.dart';
import '../domain/models/session.dart';
import '../domain/models/user_role.dart';
import 'dependencies.dart';

/// Riverpod's view of the get_it-owned data layer.
///
/// Everything the UI needs is reached through these providers, so a test can
/// swap an implementation with `ProviderScope(overrides: [...])`.

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => getIt<AuthRepository>(),
);

final googleSignInWebIdTokenProvider = StreamProvider<String>((ref) async* {
  final repository = ref.watch(authRepositoryProvider);
  await repository.initializeGoogleSignIn();
  yield* repository.googleSignInWebIdTokens;
});

final googleSignInConfiguredProvider = Provider<bool>(
  (ref) => ref.watch(authRepositoryProvider).isGoogleSignInConfigured,
);

final forgotPasswordRepositoryProvider = Provider<ForgotPasswordRepository>(
  (ref) => getIt<ForgotPasswordRepository>(),
);

final backendStatusRepositoryProvider = Provider<BackendStatusRepository>(
  (ref) => getIt<BackendStatusRepository>(),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => getIt<TaskRepository>(),
);

final lookupRepositoryProvider = Provider<LookupRepository>(
  (ref) => getIt<LookupRepository>(),
);

final meRepositoryProvider = Provider<MeRepository>(
  (ref) => getIt<MeRepository>(),
);

final assignmentRepositoryProvider = Provider<AssignmentRepository>(
  (ref) => getIt<AssignmentRepository>(),
);

final personRepositoryProvider = Provider<PersonRepository>(
  (ref) => getIt<PersonRepository>(),
);

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => getIt<HistoryRepository>(),
);

final businessRepositoryProvider = Provider<BusinessRepository>(
  (ref) => getIt<BusinessRepository>(),
);

final departmentRepositoryProvider = Provider<DepartmentRepository>(
  (ref) => getIt<DepartmentRepository>(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => getIt<SettingsRepository>(),
);

/// The active session, kept in sync with the repository's stream.
///
/// `sessionChanges` only reports changes, so start from the session that
/// already exists — a screen first built after sign-in would otherwise sit in
/// "loading" until the next refresh or sign-out.
final sessionProvider = StreamProvider<Session?>((ref) async* {
  final repository = ref.watch(authRepositoryProvider);
  yield repository.currentSession;
  yield* repository.sessionChanges;
});

/// What the signed-in user may do, for hiding actions they cannot take.
/// The server enforces the same rules; this only spares a 403.
final currentRoleProvider = Provider<UserRole>((ref) {
  final session = ref.watch(sessionProvider);
  // The stream's first event arrives a frame late. Until then, ask for the
  // session directly, so an admin's screen doesn't start out as a USER's.
  final current = session.isLoading && !session.hasValue
      ? ref.watch(authRepositoryProvider).currentSession
      : session.value;
  return current?.effectiveRole ?? UserRole.user;
});
