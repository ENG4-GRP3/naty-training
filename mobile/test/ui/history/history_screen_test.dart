import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/data/repositories/task/task_repository_mock.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/audit_event.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/ui/core/themes/dashboard_theme.dart';
import 'package:training/ui/history/widgets/history_screen.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;

  setUp(
    () => authRepository = FakeAuthRepository(session: sessionFor('Natália')),
  );
  tearDown(() => authRepository.dispose());

  Future<void> pumpHistory(
    WidgetTester tester,
    FakeHistoryRepository repository,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          historyRepositoryProvider.overrideWithValue(repository),
          lookupRepositoryProvider.overrideWithValue(
            LookupRepositoryMock(latency: Duration.zero),
          ),
        ],
        child: MaterialApp(
          theme: DashboardTheme.dark,
          home: const HistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  AuditEvent event(int rev, {AuditAction action = AuditAction.updated}) =>
      AuditEvent(
        id: 'task:$rev:t1',
        rev: rev,
        at: DateTime.now().subtract(Duration(minutes: rev)),
        actor: 'Natália',
        taskId: 'task-1',
        taskName: 'Tarefa $rev',
        status: TaskStatus.pending,
        action: action,
        description: 'atualizou a tarefa',
      );

  testWidgets('shows quiz attempts with their score and result', (
    tester,
  ) async {
    await pumpHistory(tester, FakeHistoryRepository());

    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Questionário 100% · Aprovado'), findsOneWidget);
    expect(find.text('Questionário 50% · Reprovado'), findsOneWidget);
    expect(find.textContaining('acertou 4 de 4'), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
  });

  testWidgets('filtering by company asks the server again', (tester) async {
    final repository = FakeHistoryRepository();
    await pumpHistory(tester, repository);

    await tester.tap(find.byTooltip('Filtrar por empresa'));
    await tester.pumpAndSettle();
    final company = seedTasks().first.businessName;
    await tester.tap(find.widgetWithText(ChoiceChip, company));
    await tester.pumpAndSettle();

    expect(repository.calls.last.businessId, seedTasks().first.businessId);
    // The active filter shows as a chip that removes it
    expect(find.widgetWithText(InputChip, company), findsOneWidget);
    await tester.tap(find.byTooltip('Remover filtro de empresa'));
    await tester.pumpAndSettle();
    expect(repository.calls.last.businessId, isNull);
  });

  testWidgets('a full page offers older events', (tester) async {
    final repository = FakeHistoryRepository(
      seed: [for (var rev = 1; rev <= 45; rev++) event(rev)],
    );
    await pumpHistory(tester, repository);

    await tester.scrollUntilVisible(find.text('Carregar mais'), 400);
    await tester.tap(find.text('Carregar mais'));
    await tester.pumpAndSettle();

    expect(repository.calls.last.page, 2);
    expect(find.text('Carregar mais'), findsNothing);
    await tester.scrollUntilVisible(find.text('Tarefa 1'), 400);
    expect(find.text('Tarefa 1'), findsOneWidget);
  });

  testWidgets('an empty timeline says so', (tester) async {
    await pumpHistory(tester, FakeHistoryRepository(seed: const []));

    expect(
      find.text('Nenhum evento encontrado para este filtro.'),
      findsOneWidget,
    );
  });

  testWidgets('a failure offers to try again', (tester) async {
    final repository = FakeHistoryRepository()
      ..failure = const NetworkException();
    await pumpHistory(tester, repository);

    expect(find.text('Erro ao conectar com o servidor.'), findsOneWidget);

    repository.failure = null;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Questionário 100% · Aprovado'), findsOneWidget);
  });
}
