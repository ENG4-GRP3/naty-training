import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/system/backend_status_repository.dart';
import '../data/repositories/training/training_repository.dart';
import '../domain/models/session.dart';
import 'dependencies.dart';

/// Riverpod's view of the get_it-owned data layer.
///
/// Everything the UI needs is reached through these providers, so a test can
/// swap an implementation with `ProviderScope(overrides: [...])`.

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => getIt<AuthRepository>(),
);

final backendStatusRepositoryProvider = Provider<BackendStatusRepository>(
  (ref) => getIt<BackendStatusRepository>(),
);

final trainingRepositoryProvider = Provider<TrainingRepository>(
  (ref) => getIt<TrainingRepository>(),
);

/// The active session, kept in sync with the repository's stream.
final sessionProvider = StreamProvider<Session?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.sessionChanges;
});
