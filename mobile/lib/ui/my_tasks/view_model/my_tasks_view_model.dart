import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/assignment.dart';
import '../../../utils/result.dart';

/// The tasks assigned to the signed-in user, unfinished ones first, for the
/// Tarefas tab of the USER role.
class MyTasksViewModel extends AsyncNotifier<List<MyAssignment>> {
  @override
  Future<List<MyAssignment>> build() async {
    // Another account must never see the previous one's tasks
    ref.watch(sessionProvider.select((session) => session.value?.username));
    return switch (await ref.read(assignmentRepositoryProvider).getMine()) {
      Ok(:final value) => value,
      Error(:final error) => throw error,
    };
  }

  /// Reloads from the server; the current list stays on screen meanwhile.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Object {
      // The failure is in `state` for the screen to render
    }
  }
}

final myTasksProvider =
    AsyncNotifierProvider<MyTasksViewModel, List<MyAssignment>>(
      MyTasksViewModel.new,
    );
