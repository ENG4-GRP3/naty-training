import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/assignment.dart';
import 'package:training/domain/models/lookups.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/ui/department/view_model/departments_view_model.dart';
import 'package:training/ui/tasks/view_model/lookups_view_model.dart';
import 'package:training/ui/tasks/view_model/task_list_view_model.dart';
import 'package:training/ui/user/view_model/users_view_model.dart';
import 'package:training/utils/result.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeDepartmentRepository repository;
  late FakePersonRepository people;
  late FakeTaskRepository tasks;
  late ProviderContainer container;

  const suporte = 'department-Suporte';

  Future<void> start({UserRole role = UserRole.admin}) async {
    auth = FakeAuthRepository(session: sessionFor('Natália', role: role));
    repository = FakeDepartmentRepository();
    people = FakePersonRepository();
    tasks = FakeTaskRepository(
      seed: const [
        Task(
          id: 't1',
          name: 'Treinar caixa',
          status: TaskStatus.trained,
          queues: ['Suporte', 'Comercial'],
          assignee: TaskAssignee(type: AssigneeType.queue, id: suporte),
        ),
        Task(
          id: 't2',
          name: 'Treinar estoque',
          status: TaskStatus.pending,
          // Tagged with the queue, but assigned to a person
          queues: ['Suporte'],
          assignee: TaskAssignee(type: AssigneeType.user, id: 'person-Carlos'),
        ),
      ],
    );
    container = ProviderContainer(
      // Otherwise a failed load is retried, and its future waits for that
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        departmentRepositoryProvider.overrideWithValue(repository),
        personRepositoryProvider.overrideWithValue(people),
        taskRepositoryProvider.overrideWithValue(tasks),
        lookupRepositoryProvider.overrideWithValue(
          LookupRepositoryMock(latency: Duration.zero),
        ),
      ],
    );
    container
      ..listen(visibleDepartmentsProvider, (_, _) {})
      ..listen(departmentUsageProvider, (_, _) {})
      ..listen(departmentsProvider, (_, _) {});
    await container.read(departmentListProvider.future);
    await container.read(usersProvider.future);
    await container.read(taskListProvider.future);
  }

  tearDown(() async {
    container.dispose();
    await auth.dispose();
  });

  DepartmentsViewModel viewModel() =>
      container.read(departmentListProvider.notifier);
  List<String> names() =>
      container.read(departmentListProvider).value!.map((d) => d.name).toList();
  List<String> visible() => container
      .read(visibleDepartmentsProvider)
      .value!
      .map((d) => d.name)
      .toList();

  test('lists the queues by name, and searches them', () async {
    await start();
    expect(names(), [
      'Administrador',
      'Analista',
      'Comercial',
      'Master',
      'Suporte',
    ]);

    container.read(departmentQueryProvider.notifier).search(' SUP ');
    expect(visible(), ['Suporte']);
  });

  test('only an admin manages queues', () async {
    await start();
    expect(container.read(departmentCanManageProvider), isTrue);
    container.dispose();
    await auth.dispose();
    await start(role: UserRole.supervisor);
    expect(container.read(departmentCanManageProvider), isFalse);
  });

  test('counts members and the tasks assigned, but not the tags', () async {
    await start();
    final usage = container.read(departmentUsageProvider)!;

    expect(usage[suporte]!.label, '2 membros · 1 tarefa atribuída');
    expect(
      usage['department-Analista']!.label,
      '1 membro · nenhuma tarefa atribuída',
    );
    // Nobody is in it and it has no task of its own
    expect(usage['department-Comercial'], isNull);
  });

  test(
    'a new queue joins the list and the pickers, and nothing else',
    () async {
      await start();
      final taskLoads = tasks.loadCount;
      final peopleLoads = people.loadCount;
      var pickerLoads = 0;
      container.listen(departmentsProvider, (_, next) {
        if (next.isLoading) pickerLoads++;
      });

      expect((await viewModel().save('Balcão')).isOk, isTrue);
      await container.pump();

      expect(names(), contains('Balcão'));
      expect(repository.saves.single, (id: null, name: 'Balcão'));
      expect(pickerLoads, 1);
      expect(tasks.loadCount, taskLoads);
      expect(people.loadCount, peopleLoads);
    },
  );

  test('a rename is read again where the name shows', () async {
    await start();
    final taskLoads = tasks.loadCount;
    final peopleLoads = people.loadCount;

    await viewModel().save('Zeladoria', id: 'department-Analista');
    await container.read(usersProvider.future);
    await container.read(taskListProvider.future);

    // Back in order, and still one queue
    expect(names(), [
      'Administrador',
      'Comercial',
      'Master',
      'Suporte',
      'Zeladoria',
    ]);
    expect(tasks.loadCount, greaterThan(taskLoads));
    expect(people.loadCount, greaterThan(peopleLoads));
  });

  test('a refused name leaves the list alone and says why', () async {
    await start();

    final result = await viewModel().save('SUPORTE');

    expect(
      (result as Error<Department>).error,
      isA<ApiException>().having(
        (e) => e.message,
        'message',
        'Já existe uma fila com o nome SUPORTE',
      ),
    );
    expect(names(), hasLength(5));
  });

  test('deleting removes at once and puts the queue back on failure', () async {
    await start();
    repository
      ..gate = Completer<void>()
      ..failure = const ApiException('Em uso', statusCode: 409);

    final pending = viewModel().delete(suporte);
    expect(names(), isNot(contains('Suporte')));

    repository.gate!.complete();
    expect((await pending).isError, isTrue);
    expect(names(), hasLength(5));
    expect(names().last, 'Suporte');
  });

  test('a successful delete stays deleted', () async {
    await start();
    final peopleLoads = people.loadCount;

    expect((await viewModel().delete(suporte)).isOk, isTrue);
    await container.read(usersProvider.future);

    expect(repository.deleted, [suporte]);
    expect(names(), isNot(contains('Suporte')));
    // Its members left it
    expect(people.loadCount, greaterThan(peopleLoads));
  });

  test('deleting a queue that is already gone asks nothing', () async {
    await start();
    expect((await viewModel().delete('nope')).isOk, isTrue);
    expect(repository.deleted, isEmpty);
  });

  test('a failed reload is an error, and the next one recovers', () async {
    await start();

    repository.loadFailure = const NetworkException();
    await viewModel().refresh();
    expect(container.read(departmentListProvider).hasError, isTrue);

    repository.loadFailure = null;
    await viewModel().refresh();
    expect(container.read(departmentListProvider).hasError, isFalse);
    expect(names(), hasLength(5));
  });
}
