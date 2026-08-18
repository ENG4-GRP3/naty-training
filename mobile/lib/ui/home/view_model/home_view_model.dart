import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../data/repositories/system/backend_status_repository.dart';
import '../../../utils/result.dart';
import 'home_state.dart';

/// ViewModel for [HomeScreen].
///
/// The View never touches a repository: it reads [HomeState] and calls the
/// commands here, which is what keeps the V and the VM separable in tests.
class HomeViewModel extends Notifier<HomeState> {
  @override
  HomeState build() => const HomeState();

  BackendStatusRepository get _repository =>
      ref.read(backendStatusRepositoryProvider);

  /// Probes the API and folds the outcome into [state].
  Future<void> checkBackend() async {
    if (state.isChecking) return;
    state = state.copyWith(probe: BackendProbeStatus.checking, detail: null);

    final result = await _repository.ping();

    state = switch (result) {
      Ok(:final value) => state.copyWith(
        probe: BackendProbeStatus.reachable,
        detail: value,
      ),
      Error(:final error) => state.copyWith(
        probe: BackendProbeStatus.unreachable,
        detail: error.toString(),
      ),
    };
  }
}

final homeViewModelProvider = NotifierProvider<HomeViewModel, HomeState>(
  HomeViewModel.new,
);
