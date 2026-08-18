import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/ui/home/view_model/home_state.dart';
import 'package:training/ui/home/view_model/home_view_model.dart';
import 'package:training/utils/result.dart';

import '../../support/fakes.dart';

void main() {
  ProviderContainer containerWith(FakeBackendStatusRepository repository) {
    return ProviderContainer.test(
      overrides: [
        backendStatusRepositoryProvider.overrideWithValue(repository),
      ],
    );
  }

  test('starts idle', () {
    final container = containerWith(
      FakeBackendStatusRepository(const Result.ok('url')),
    );

    expect(
      container.read(homeViewModelProvider).probe,
      BackendProbeStatus.idle,
    );
  });

  test('a reachable backend surfaces the URL that answered', () async {
    final repository = FakeBackendStatusRepository(
      const Result.ok('http://10.0.2.2:8080'),
    );
    final container = containerWith(repository);

    await container.read(homeViewModelProvider.notifier).checkBackend();

    final state = container.read(homeViewModelProvider);
    expect(state.probe, BackendProbeStatus.reachable);
    expect(state.detail, 'http://10.0.2.2:8080');
  });

  test('an unreachable backend surfaces the failure', () async {
    final repository = FakeBackendStatusRepository(
      const Result.error(NetworkException('no route to host')),
    );
    final container = containerWith(repository);

    await container.read(homeViewModelProvider.notifier).checkBackend();

    final state = container.read(homeViewModelProvider);
    expect(state.probe, BackendProbeStatus.unreachable);
    expect(state.detail, contains('no route to host'));
  });

  test('a second probe is ignored while the first is in flight', () async {
    final repository = FakeBackendStatusRepository(const Result.ok('url'))
      ..gate = Completer<void>();
    final container = containerWith(repository);
    final viewModel = container.read(homeViewModelProvider.notifier);

    final first = viewModel.checkBackend();
    expect(container.read(homeViewModelProvider).isChecking, isTrue);

    await viewModel.checkBackend();
    expect(repository.pingCount, 1);

    repository.gate!.complete();
    await first;
    expect(repository.pingCount, 1);
    expect(container.read(homeViewModelProvider).isChecking, isFalse);
  });
}
