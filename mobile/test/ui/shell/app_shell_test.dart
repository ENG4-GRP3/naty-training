import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/training/training_repository.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/routing/routes.dart';
import 'package:training/ui/core/ui/app_navigation_bar.dart';
import 'package:training/ui/login/widgets/login_screen.dart';
import 'package:training/ui/shell/widgets/app_shell.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;

  setUp(() => authRepository = FakeAuthRepository());
  tearDown(() => authRepository.dispose());

  Future<void> pumpShell(
    WidgetTester tester, {
    String route = Routes.dashboard,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          trainingRepositoryProvider.overrideWithValue(
            TrainingRepositoryMock(latency: Duration.zero),
          ),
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

    testWidgets('the tasks route opens the shell on Tarefas', (tester) async {
      await pumpShell(tester, route: Routes.tasks);

      expect(find.byType(AppShell), findsOneWidget);
      expect(currentTab(tester), AppDestination.tasks.index);
      expect(tasksBoard, findsOneWidget);
    });

    testWidgets('losing the session returns to login', (tester) async {
      await authRepository.signIn(username: 'naty', password: 'correct');
      await pumpShell(tester);

      // What a failed token refresh does
      await authRepository.signOut();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
    });
  });

  // MetricCard labels read "<status>: <count>" plus the texts inside
  testWidgets('dashboard shows the counters and the training list', (
    tester,
  ) async {
    await pumpShell(tester);

    expect(find.text('Olá, Natália'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Pendentes: 3')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Agendados: 2')), findsOneWidget);
    expect(find.text('Onboarding do módulo financeiro'), findsOneWidget);
  });

  testWidgets('tapping a metric card filters the list', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.bySemanticsLabel(RegExp('^Cancelados: 1')));
    await tester.pumpAndSettle();

    expect(find.text('1 de 8 treinamentos'), findsOneWidget);
    expect(find.text('Relatórios gerenciais'), findsOneWidget);
    expect(find.text('Onboarding do módulo financeiro'), findsNothing);
  });

  testWidgets('search filters by company', (tester) async {
    await pumpShell(tester);

    await tester.enterText(find.byType(TextField), 'grupo vale');
    await tester.pumpAndSettle();

    expect(find.text('1 de 8 treinamentos'), findsOneWidget);
    expect(find.text('Configuração de perfis de acesso'), findsOneWidget);
  });

  testWidgets('trainings tab switches between mine and all', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('Treinamentos').last);
    await tester.pumpAndSettle();

    expect(find.text('Atendimento via chat'), findsOneWidget);
    expect(find.text('Rotinas de estoque'), findsNothing);

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();

    expect(find.text('Rotinas de estoque'), findsOneWidget);
  });
}
