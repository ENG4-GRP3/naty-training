import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/training/training_repository.dart';
import 'package:training/ui/dashboard/widgets/dashboard_shell.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;

  setUp(() => authRepository = FakeAuthRepository());
  tearDown(() => authRepository.dispose());

  Future<void> pumpShell(WidgetTester tester) async {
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
        child: const MaterialApp(home: DashboardShell()),
      ),
    );
    await tester.pumpAndSettle();
  }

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
