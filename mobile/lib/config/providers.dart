import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/lookup/lookup_repository.dart';
import '../data/repositories/me/me_repository.dart';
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
final currentRoleProvider = Provider<UserRole>(
  (ref) => ref.watch(sessionProvider).value?.effectiveRole ?? UserRole.user,
);
