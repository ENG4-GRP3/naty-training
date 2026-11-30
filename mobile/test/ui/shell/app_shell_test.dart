import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/data/repositories/settings/settings_repository.dart';
import 'package:training/domain/models/profile.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/routing/routes.dart';
import 'package:training/ui/core/ui/app_navigation_bar.dart';
import 'package:training/ui/login/widgets/login_screen.dart';
import 'package:training/ui/shell/widgets/app_shell.dart';
import 'package:training/ui/user/widgets/users_screen.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakePersonRepository personRepository;

  // Natália is responsible for four of the thirteen seeded tasks
  setUp(() {
    authRepository = FakeAuthRepository(session: sessionFor('Natália'));
    personRepository = FakePersonRepository();
  });
  tearDown(() => authRepository.dispose());

  Future<void> pumpShell(
    WidgetTester tester, {
    String route = Routes.dashboard,
    FakeTaskRepository? tasks,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepositoryMemory(),
          ),
          taskRepositoryProvider.overrideWithValue(
            tasks ?? FakeTaskRepository(),
          ),
          meRepositoryProvider.overrideWithValue(
            FakeMeRepository(
              profile: const Profile(
                id: 'person-natalia',
                username: 'Natália',
                name: 'Natália Hang',
              ),
            ),
          ),
          lookupRepositoryProvider.overrideWithValue(
            LookupRepositoryMock(latency: Duration.zero),
          ),
          assignmentRepositoryProvider.overrideWithValue(
            FakeAssignmentRepository(),
          ),
          personRepositoryProvider.overrideWithValue(personRepository),
          historyRepositoryProvider.overrideWithValue(FakeHistoryRepository()),
        ],
        // Straight into the shell, but through the real router so that
        // leaving it for login works
        child: MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          onGenerateInitialRoutes: (_) => [
            AppRouter.onGenerateRoute(RouteSettings(name: route)),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder barItem(AppDestination destination) => find.descendant(
    of: find.byType(AppNavigationBar),
    matching: find.text(destination.label),
  );

  int currentTab(WidgetTester tester) => tester
      .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
      .currentIndex;

  // Only the selected page of the IndexedStack receives taps
  final tasksBoard = find.text('Filtrar').hitTestable();

  group('navigation', () {
    testWidgets('the bar lists every destination and starts on Dashboard', (
      tester,
    ) async {
      await pumpShell(tester);

      for (final destination in AppDestination.values) {
        expect(barItem(destination), findsOneWidget);
      }
      expect(currentTab(tester), AppDestination.dashboard.index);
      expect(tasksBoard, findsNothing);
    });

    testWidgets('Tarefas shows the Kanban board', (tester) async {
      await pumpShell(tester);

      await tester.tap(barItem(AppDestination.tasks));
      await tester.pumpAndSettle();

      expect(currentTab(tester), AppDestination.tasks.index);
      expect(tasksBoard, findsOneWidget);
    });

    testWidgets('a USER gets their assigned tasks under Tarefas', (
      tester,
    ) async {
      authRepository = FakeAuthRepository(
        session: sessionFor('Maria', role: UserRole.user),
      );
      await pumpShell(tester, route: Routes.tasks);

      expect(find.text('Minhas Tarefas'), findsOneWidget);
      expect(find.text('Uso do Kanban'), findsOneWidget);
      expect(tasksBoard, findsNothing);
    });

    testWidgets('Usuários lists the people with their role and queues', (
      tester,
    ) async {
      await pumpShell(tester);

      await tester.tap(barItem(AppDestination.users));
      await tester.pumpAndSettle();

      expect(find.text('Marina'), findsOneWidget);
      expect(find.text('Supervisor'), findsOneWidget);
      expect(find.text('Novo').hitTestable(), findsOneWidget);
    });

    testWidgets('the Dashboard opens the Histórico', (tester) async {
      await pumpShell(tester);

      await tester.tap(find.byTooltip('Histórico'));
      await tester.pumpAndSettle();

      expect(find.text('Questionário 100% · Aprovado'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AppShell), findsOneWidget);
    });

    testWidgets('the tasks route opens the shell on Tarefas', (tester) async {
      await pumpShell(tester, route: Routes.tasks);

      expect(find.byType(AppShell), findsOneWidget);
      expect(currentTab(tester), AppDestination.tasks.index);
      expect(tasksBoard, findsOneWidget);
    });

    testWidgets('losing the session returns to login', (tester) async {
      await pumpShell(tester);

      // What a failed token refresh does
      await authRepository.signOut();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
    });
  });

  group('roles', () {
    Future<void> pumpAs(
      WidgetTester tester,
      UserRole role, {
      FakeTaskRepository? tasks,
    }) async {
      await authRepository.dispose();
      authRepository = FakeAuthRepository(
        session: sessionFor('Maria', role: role),
      );
      await pumpShell(tester, tasks: tasks);
    }

    testWidgets('a USER has no Usuários, and the people are never requested', (
      tester,
    ) async {
      await pumpAs(tester, UserRole.user);

      expect(barItem(AppDestination.users), findsNothing);
      for (final destination in AppDestination.values) {
        if (destination == AppDestination.users) continue;
        expect(barItem(destination), findsOneWidget);
        await tester.tap(barItem(destination));
        await tester.pumpAndSettle();
      }

      // The last tab is Perfil, now one place earlier in the bar
      expect(find.text('Alterar Senha').hitTestable(), findsOneWidget);
      expect(personRepository.loadCount, 0);
    });

    testWidgets('a USER opens no companies and creates nothing', (
      tester,
    ) async {
      await pumpAs(tester, UserRole.user);

      expect(find.byTooltip('Empresas'), findsNothing);
      expect(find.text('Novo'), findsNothing);
      // Their own events, which the server scopes
      expect(find.byTooltip('Histórico'), findsOneWidget);
    });

    testWidgets('a USER sees all they are sent under Treinamentos', (
      tester,
    ) async {
      await pumpAs(tester, UserRole.user);

      await tester.tap(barItem(AppDestination.trainings));
      await tester.pumpAndSettle();

      expect(find.text('Meus'), findsNothing);
      expect(find.text('Todos').hitTestable(), findsNothing);
      // Assigned to them rather than run by them, so not filtered by name
      expect(find.text('Gestão de tarefas').hitTestable(), findsOneWidget);
    });

    testWidgets('a USER without trainings is not told to create one', (
      tester,
    ) async {
      await pumpAs(tester, UserRole.user, tasks: FakeTaskRepository(seed: []));

      expect(find.textContaining('Toque em Novo'), findsNothing);
      expect(
        find.textContaining('Nenhum treinamento atribuído a você'),
        findsOneWidget,
      );
    });

    for (final role in [UserRole.supervisor, UserRole.admin]) {
      testWidgets('${role.name} keeps every tab and the companies', (
        tester,
      ) async {
        await pumpAs(tester, role);

        for (final destination in AppDestination.values) {
          expect(barItem(destination), findsOneWidget);
        }
        expect(find.byTooltip('Empresas'), findsOneWidget);
        expect(find.text('Novo').hitTestable(), findsOneWidget);
      });
    }

    testWidgets('losing the role closes the tab it gave', (tester) async {
      await pumpAs(tester, UserRole.admin);
      await tester.tap(barItem(AppDestination.users));
      await tester.pumpAndSettle();
      expect(find.byType(UsersScreen).hitTestable(), findsOneWidget);

      authRepository.replaceSession(sessionFor('Maria', role: UserRole.user));
      await tester.pumpAndSettle();

      expect(barItem(AppDestination.users), findsNothing);
      expect(find.byType(UsersScreen), findsNothing);
      expect(currentTab(tester), AppDestination.dashboard.index);
      expect(tester.takeException(), isNull);
    });
  });

  // MetricCard labels read "<status>: <count>" plus the texts inside
  testWidgets('dashboard shows the counters and the training list', (
    tester,
  ) async {
    await pumpShell(tester);

    // First name of the profile, not the login
    expect(find.text('Olá, Natália'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Pendentes: 3')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Agendados: 2')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Em treinamento: 2')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Treinados: 2')), findsOneWidget);
    expect(find.text('Gestão de tarefas'), findsOneWidget);
  });

  testWidgets('tapping a metric card filters the list', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.bySemanticsLabel(RegExp('^Em treinamento: 2')));
    await tester.pumpAndSettle();

    expect(find.text('2 de 13 treinamentos'), findsOneWidget);
    expect(find.text('Uso do Kanban'), findsOneWidget);
    expect(find.text('Gestão de tarefas'), findsNothing);
  });

  testWidgets('search filters by company', (tester) async {
    await pumpShell(tester);

    await tester.enterText(find.byType(TextField), 'grupo vale');
    await tester.pumpAndSettle();

    expect(find.text('2 de 13 treinamentos'), findsOneWidget);
    expect(find.text('Configurar departamentos'), findsOneWidget);
    expect(find.text('Navegação básica'), findsOneWidget);
  });

  testWidgets('trainings tab switches between mine and all', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('Treinamentos').last);
    await tester.pumpAndSettle();

    // "Meus" are the ones the signed-in user is responsible for
    expect(find.text('Configurar departamentos'), findsOneWidget);
    expect(find.text('Gestão de tarefas'), findsNothing);

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();

    expect(find.text('Gestão de tarefas'), findsOneWidget);
  });

  testWidgets('a step ticked on Tarefas is counted on the Dashboard', (
    tester,
  ) async {
    await pumpShell(tester, route: Routes.tasks);

    // The open card is "Gestão de tarefas", pending with five steps
    for (final step in [
      'Ensinar a adicionar',
      'Ensinar a editar',
      'Ensinar a remover',
    ]) {
      await tester.tap(find.text(step));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Ver mais'));
    await tester.pumpAndSettle();
    for (final step in ['Ensinar a filtrar', 'Ensinar a exportar relatório']) {
      await tester.ensureVisible(find.text(step));
      await tester.tap(find.text(step));
      await tester.pumpAndSettle();
    }

    await tester.tap(barItem(AppDestination.dashboard));
    await tester.pumpAndSettle();

    // Every step done: the task moved from pending to trained
    expect(find.bySemanticsLabel(RegExp('^Pendentes: 2')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Treinados: 3')), findsOneWidget);
  });
}
