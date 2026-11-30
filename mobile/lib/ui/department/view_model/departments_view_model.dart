import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/assignment.dart';
import '../../../domain/models/lookups.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/result.dart';
import '../../tasks/view_model/lookups_view_model.dart';
import '../../tasks/view_model/task_list_view_model.dart';
import '../../user/view_model/users_view_model.dart';

/// Every queue, for the Filas screen.
class DepartmentsViewModel extends AsyncNotifier<List<Department>> {
  @override
  Future<List<Department>> build() async {
    // Another account must never see the previous one's list
    ref.watch(sessionProvider.select((session) => session.value?.username));
    final result = await ref
        .read(departmentRepositoryProvider)
        .getDepartments();
    return switch (result) {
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

  /// Creates a queue, or renames the one with [id]. Not optimistic: the
  /// server refuses a name another queue has.
  Future<Result<Department>> save(String name, {String? id}) async {
    final repository = ref.read(departmentRepositoryProvider);
    final result = id == null
        ? await repository.create(name)
        : await repository.rename(id, name);

    if (result case Ok(:final value)) {
      state = AsyncData(
        [
          for (final department in _departments)
            if (department.id != value.id) department,
          value,
        ]..sort(Department.compareByName),
      );
      // A new queue has nobody and no task yet
      _queuesChanged(inUse: id != null);
    }
    return result;
  }

  /// Removes the queue. Optimistic: it leaves the list at once and comes back
  /// if the server refuses, as it does while tasks are assigned to it.
  Future<Result<void>> delete(String id) async {
    final departments = _departments;
    final index = departments.indexWhere((d) => d.id == id);
    if (index == -1) return const Result.ok(null);

    final removed = departments[index];
    state = AsyncData([...departments]..removeAt(index));
    final result = await ref.read(departmentRepositoryProvider).delete(id);
    if (result.isError && !_departments.any((d) => d.id == id)) {
      state = AsyncData(
        [..._departments, removed]..sort(Department.compareByName),
      );
    } else if (result.isOk) {
      _queuesChanged(inUse: true);
    }
    return result;
  }

  /// The task and user forms pick from the queues. When people or tasks may be
  /// in one, they show its name too, so all of them are read again.
  void _queuesChanged({required bool inUse}) {
    ref.invalidate(departmentsProvider);
    if (!inUse) return;
    ref
      ..invalidate(peopleProvider)
      ..invalidate(usersProvider)
      ..invalidate(taskListProvider);
  }

  List<Department> get _departments => state.value ?? const [];
}

final departmentListProvider =
    AsyncNotifierProvider<DepartmentsViewModel, List<Department>>(
      DepartmentsViewModel.new,
    );

/// Who may add, rename and delete queues. The server enforces it too.
final departmentCanManageProvider = Provider<bool>(
  (ref) => ref.watch(currentRoleProvider) == UserRole.admin,
);

/// How much a queue is used, for its row and for the question before deleting.
class DepartmentUsage {
  const DepartmentUsage({this.members = 0, this.tasks = 0});

  final int members;

  /// Tasks assigned to the queue, whatever their status. Tags don't count.
  final int tasks;

  /// "2 membros · 1 tarefa atribuída".
  String get label => [
    switch (members) {
      0 => 'Nenhum membro',
      1 => '1 membro',
      _ => '$members membros',
    },
    switch (tasks) {
      0 => 'nenhuma tarefa atribuída',
      1 => '1 tarefa atribuída',
      _ => '$tasks tarefas atribuídas',
    },
  ].join(' · ');
}

/// Each queue's usage, by its id; a queue nobody uses has no entry. Null until
/// people and tasks are loaded, so a row never claims a queue is empty.
final departmentUsageProvider = Provider<Map<String, DepartmentUsage>?>((ref) {
  final people = ref.watch(usersProvider).value;
  final tasks = ref.watch(taskListProvider).value;
  if (people == null || tasks == null) return null;

  final members = <String, int>{};
  for (final person in people) {
    for (final queue in person.queues) {
      members.update(queue.id, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final assigned = <String, int>{};
  for (final task in tasks) {
    if (task.assignee case TaskAssignee(type: AssigneeType.queue, :final id)) {
      assigned.update(id, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return {
    for (final id in {...members.keys, ...assigned.keys})
      id: DepartmentUsage(members: members[id] ?? 0, tasks: assigned[id] ?? 0),
  };
});

/// What was typed in the search box.
class DepartmentQueryViewModel extends Notifier<String> {
  @override
  String build() => '';

  void search(String query) => state = query;
}

/// Auto-disposed, so the screen never reopens filtered behind an empty box.
final departmentQueryProvider =
    NotifierProvider.autoDispose<DepartmentQueryViewModel, String>(
      DepartmentQueryViewModel.new,
    );

/// The queues the list shows, after the search.
final visibleDepartmentsProvider =
    Provider.autoDispose<AsyncValue<List<Department>>>((ref) {
      final needle = ref.watch(departmentQueryProvider).trim().toLowerCase();
      return ref
          .watch(departmentListProvider)
          .whenData(
            (departments) => [
              for (final department in departments)
                if (department.name.toLowerCase().contains(needle)) department,
            ],
          );
    });
