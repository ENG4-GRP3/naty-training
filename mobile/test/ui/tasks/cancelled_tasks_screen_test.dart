import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/ui/core/themes/task_colors.dart';
import 'package:training/ui/tasks/widgets/cancelled_tasks_screen.dart';
import 'package:training/ui/tasks/widgets/tasks_screen.dart';

void main() {
  void useTallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('shows only the filter and red cards', (tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: CancelledTasksScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tarefas Canceladas'), findsOneWidget);
    expect(find.text('Filtrar'), findsOneWidget);
    expect(find.text('Adicionar'), findsNothing);
    expect(find.text('Integração com o ERP'), findsOneWidget);
    expect(find.text('Mapear campos do ERP'), findsOneWidget);

    final redHeaders = find.byWidgetPredicate(
      (widget) =>
          widget is Material && widget.color == TaskColors.cancelledHeader,
    );
    expect(redHeaders, findsNWidgets(4));
  });

  testWidgets('Canceladas opens the page and its active button goes back', (
    tester,
  ) async {
    useTallView(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: TasksScreen(),
          onGenerateRoute: AppRouter.onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();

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
}
