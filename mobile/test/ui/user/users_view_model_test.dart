import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/person.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/ui/tasks/view_model/task_list_view_model.dart';
import 'package:training/ui/user/view_model/users_view_model.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakePersonRepository repository;
  late FakeTaskRepository tasks;
  late ProviderContainer container;

  setUp(() async {
    authRepository = FakeAuthRepository(session: sessionFor('Natália'));
    repository = FakePersonRepository();
    tasks = FakeTaskRepository();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepository),
        personRepositoryProvider.overrideWithValue(repository),
        taskRepositoryProvider.overrideWithValue(tasks),
        lookupRepositoryProvider.overrideWithValue(
          LookupRepositoryMock(latency: Duration.zero),
        ),
      ],
    );
    container
      ..listen(usersProvider, (_, _) {})
      ..listen(visibleUsersProvider, (_, _) {})
      ..listen(taskListProvider, (_, _) {});
    await container.read(usersProvider.future);
    await container.read(taskListProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await authRepository.dispose();
  });

  UsersViewModel viewModel() => container.read(usersProvider.notifier);
  List<Person> people() => container.read(usersProvider).value!;
  List<String> visibleNames() =>
      container.read(visibleUsersProvider).value!.map((p) => p.name).toList();

  const maria = PersonDraft(
    name: 'Maria',
    email: 'maria@naty.com.br',
    phone: '45999990000',
    password: 'segredo1',
    role: UserRole.user,
    queueIds: ['department-Suporte'],
  );

  test('loads everyone, by name', () {
    expect(people().map((p) => p.name), [
      'Carlos',
      'Marina',
      'Natália',
      'Rafael',
    ]);
  });

  test('searches by name, email or phone, and filters by situation', () async {
    final filter = container.read(usersFilterProvider.notifier);

    filter.search('mar');
    expect(visibleNames(), ['Marina']);
    filter.search('natalia@');
    expect(visibleNames(), ['Natália']);
    filter.search('3333');
    expect(visibleNames(), ['Rafael']);

    filter.search('');
    await viewModel().save(maria.copyWith(active: false));
    filter.toggleStatus(UserStatusFilter.inactive);
    expect(visibleNames(), ['Maria']);
    // Picking it again shows everyone
    filter.toggleStatus(UserStatusFilter.inactive);
    expect(visibleNames(), hasLength(5));
  });

  test('a new person joins the list with the queues the server kept', () async {
    final loads = tasks.loadCount;

    final result = await viewModel().save(maria);

    final created = result.valueOrNull!;
    expect(created.queues.map((q) => q.name), ['Suporte']);
    expect(people().map((p) => p.name), contains('Maria'));
    // Queues decide who tasks reach, so the board is read again
    await container.read(taskListProvider.future);
    expect(tasks.loadCount, greaterThan(loads));
  });

  test('an edit replaces the person in place', () async {
    final carlos = people().first;

    await viewModel().save(
      PersonDraft(
        name: carlos.name,
        email: carlos.email!,
        phone: carlos.phone!,
        role: UserRole.supervisor,
      ),
      id: carlos.id,
    );

    expect(repository.drafts.single.id, carlos.id);
    expect(people().first.role, UserRole.supervisor);
    expect(people(), hasLength(4));
  });

  test('a failed save leaves the list alone and says why', () async {
    repository.failure = const ApiException(
      'Já existe um usuário com o nome Maria',
    );

    final result = await viewModel().save(maria);

    expect(result.isError, isTrue);
    expect(people(), hasLength(4));
  });

  test(
    'deleting removes at once and puts the person back on failure',
    () async {
      final rafael = people().last;
      repository
        ..gate = Completer<void>()
        ..failure = const NetworkException();

      final pending = viewModel().delete(rafael.id);
      expect(people().map((p) => p.name), isNot(contains('Rafael')));

      repository.gate!.complete();
      expect((await pending).isError, isTrue);
      expect(people().map((p) => p.name), contains('Rafael'));
    },
  );

  test('a successful delete stays deleted', () async {
    final rafael = people().last;

    expect((await viewModel().delete(rafael.id)).isOk, isTrue);

    expect(people().map((p) => p.name), isNot(contains('Rafael')));
    expect(repository.deleted, [rafael.id]);
  });
}
