import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/ui/core/themes/task_colors.dart';
import 'package:training/ui/tasks/widgets/cancelled_tasks_screen.dart';
import 'package:training/ui/tasks/widgets/tasks_screen.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeTaskRepository taskRepository;

  setUp(() {
    authRepository = FakeAuthRepository(session: sessionFor('Natália'));
    taskRepository = FakeTaskRepository();
  });
  tearDown(() => authRepository.dispose());

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          taskRepositoryProvider.overrideWithValue(taskRepository),
          lookupRepositoryProvider.overrideWithValue(
            LookupRepositoryMock(latency: Duration.zero),
          ),
        ],
        child: MaterialApp(
          home: home,
          onGenerateRoute: AppRouter.onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final redHeaders = find.byWidgetPredicate(
    (widget) =>
        widget is Material && widget.color == TaskColors.cancelledHeader,
  );

  testWidgets('shows only the filter and red cards', (tester) async {
    await pump(tester, const CancelledTasksScreen());

    expect(find.text('Tarefas Canceladas'), findsOneWidget);
    expect(find.text('Filtrar'), findsOneWidget);
    expect(find.text('Adicionar'), findsNothing);
    expect(find.text('Integração com o ERP'), findsOneWidget);
    expect(find.text('Mapear campos do ERP'), findsOneWidget);
    expect(redHeaders, findsNWidgets(4));
  });

  testWidgets('Canceladas opens the page and its active button goes back', (
    tester,
  ) async {
    await pump(tester, const TasksScreen());

    await tester.scrollUntilVisible(find.text('Canceladas'), 200);
    await tester.tap(find.text('Canceladas'));
    await tester.pumpAndSettle();
    expect(find.byType(CancelledTasksScreen), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Canceladas'), 200);
    await tester.tap(find.text('Canceladas'));
    await tester.pumpAndSettle();
    expect(find.byType(CancelledTasksScreen), findsNothing);
    expect(find.text('Tarefas'), findsOneWidget);
  });

  testWidgets('Reabrir sends the task back to Pendente', (tester) async {
    await pump(tester, const CancelledTasksScreen());

    await tester.tap(find.byTooltip('Ações').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reabrir'));
    await tester.pumpAndSettle();

    expect(redHeaders, findsNWidgets(3));
    expect(find.text('Integração com o ERP'), findsNothing);
    expect(taskRepository.writes.single.status, TaskStatus.pending);
  });
}
