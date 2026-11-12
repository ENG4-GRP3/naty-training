import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/person.dart';
import '../../../utils/result.dart';
import '../../tasks/view_model/lookups_view_model.dart';
import '../../tasks/view_model/task_list_view_model.dart';

/// Everyone in the company, for the Usuários tab, with their role and queues.
class UsersViewModel extends AsyncNotifier<List<Person>> {
  @override
  Future<List<Person>> build() async {
    // Another account must never see the previous one's list
    ref.watch(sessionProvider.select((session) => session.value?.username));
    return switch (await ref.read(personRepositoryProvider).getPeople()) {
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

  /// Creates a person, or saves [draft] over the one with [id]. Not
  /// optimistic: the server decides the role and queues that stick.
  Future<Result<Person>> save(PersonDraft draft, {String? id}) async {
    final repository = ref.read(personRepositoryProvider);
    final result = id == null
        ? await repository.create(draft)
        : await repository.update(id, draft);

    if (result case Ok(:final value)) {
      final people = [
        for (final person in _people)
          if (person.id != value.id) person,
        value,
      ]..sort(_byName);
      state = AsyncData(people);
      _peopleChanged(queuesChanged: draft.queueIds != null);
    }
    return result;
  }

  /// Removes the person and their login account. Optimistic: they leave the
  /// list at once and come back if the server refuses.
  Future<Result<void>> delete(String id) async {
    final people = _people;
    final index = people.indexWhere((p) => p.id == id);
    if (index == -1) return const Result.ok(null);

    final removed = people[index];
    state = AsyncData([...people]..removeAt(index));
    final result = await ref.read(personRepositoryProvider).delete(id);
    if (result.isError && !_people.any((p) => p.id == id)) {
      state = AsyncData([..._people, removed]..sort(_byName));
    } else if (result.isOk) {
      _peopleChanged(queuesChanged: true);
    }
    return result;
  }

  /// Names show in the task form, and queues decide who tasks reach, so
  /// both are read again.
  void _peopleChanged({required bool queuesChanged}) {
    ref.invalidate(peopleProvider);
    if (queuesChanged) ref.invalidate(taskListProvider);
  }

  List<Person> get _people => state.value ?? const [];

  static int _byName(Person a, Person b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());
}

final usersProvider = AsyncNotifierProvider<UsersViewModel, List<Person>>(
  UsersViewModel.new,
);

/// Which people the Usuários list shows.
enum UserStatusFilter { all, active, inactive }

class UsersFilter {
  const UsersFilter({this.query = '', this.status = UserStatusFilter.all});

  final String query;
  final UserStatusFilter status;

  /// Whether [person] passes: by situation, and by name, email or phone.
  bool matches(Person person) {
    final bySituation = switch (status) {
      UserStatusFilter.all => true,
      UserStatusFilter.active => person.active,
      UserStatusFilter.inactive => !person.active,
    };
    if (!bySituation) return false;

    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final digits = needle.replaceAll(RegExp(r'\D'), '');
    return person.name.toLowerCase().contains(needle) ||
        (person.email?.toLowerCase().contains(needle) ?? false) ||
        (digits.isNotEmpty && (person.phone?.contains(digits) ?? false));
  }
}

class UsersFilterViewModel extends Notifier<UsersFilter> {
  @override
  UsersFilter build() => const UsersFilter();

  void search(String query) =>
      state = UsersFilter(query: query, status: state.status);

  /// Picking the situation already on shows everyone again.
  void toggleStatus(UserStatusFilter status) => state = UsersFilter(
    query: state.query,
    status: state.status == status ? UserStatusFilter.all : status,
  );
}

final usersFilterProvider = NotifierProvider<UsersFilterViewModel, UsersFilter>(
  UsersFilterViewModel.new,
);

/// The people the list shows, after the search and the situation filter.
final visibleUsersProvider = Provider<AsyncValue<List<Person>>>((ref) {
  final filter = ref.watch(usersFilterProvider);
  return ref
      .watch(usersProvider)
      .whenData(
        (people) => [
          for (final p in people)
            if (filter.matches(p)) p,
        ],
      );
});
