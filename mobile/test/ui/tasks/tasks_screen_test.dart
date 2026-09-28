import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/ui/tasks/widgets/status_ribbon.dart';
import 'package:training/ui/tasks/widgets/task_action_bar.dart';
import 'package:training/ui/tasks/widgets/tasks_screen.dart';

void main() {
  Widget buildTestableScreen() {
    return const ProviderScope(child: MaterialApp(home: TasksScreen()));
  }

  testWidgets('renders all Kanban stages and components', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildTestableScreen());
    await tester.pumpAndSettle();

    // Título e barra de ações
    expect(find.text('Tarefas'), findsOneWidget);
    expect(find.byType(TaskActionBar), findsOneWidget);
    expect(find.text('Filtrar'), findsOneWidget);
    expect(find.text('Adicionar'), findsOneWidget);

    // Card expandido inicial: tags de perfil e checklist de etapas
    expect(find.text('Suporte'), findsOneWidget);
    expect(find.text('Administrador'), findsOneWidget);
    expect(find.text('Master'), findsOneWidget);
    expect(find.text('Analista'), findsOneWidget);
    expect(find.text('Ensinar a adicionar'), findsOneWidget);
    expect(find.text('Ensinar a editar'), findsOneWidget);
    expect(find.text('Ensinar a remover'), findsOneWidget);

    // Seções de status com o ribbon verde; a lista é preguiçosa, então rola até cada uma
    for (final stage in [
      'Pendente',
      'Ag. Treinamento',
      'Em Treinamento',
      'Treinado',
    ]) {
      await tester.scrollUntilVisible(find.text(stage), 200);
      expect(find.widgetWithText(StatusRibbon, stage), findsOneWidget);
    }

    // Botão de canceladas no fim da lista
    await tester.scrollUntilVisible(find.text('Canceladas'), 200);
    expect(find.text('Canceladas'), findsOneWidget);
  });

  testWidgets('Ver mais reveals the remaining steps', (tester) async {
    await tester.pumpWidget(buildTestableScreen());
    await tester.pump();

    expect(find.text('Ensinar a filtrar'), findsNothing);
    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);

    await tester.ensureVisible(find.text('Ver mais'));
    await tester.tap(find.text('Ver mais'));
    await tester.pump();

    expect(find.text('Ensinar a filtrar'), findsOneWidget);
    expect(find.text('Ver menos'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
  });

  testWidgets('toggles checklist item on tap', (tester) async {
    await tester.pumpWidget(buildTestableScreen());
    await tester.pump();

    // Clica na etapa "Ensinar a adicionar"
    final stepFinder = find.text('Ensinar a adicionar');
    expect(stepFinder, findsOneWidget);

    await tester.tap(stepFinder);
    await tester.pump();

    // Deve alternar o checkbox
    expect(find.byIcon(Icons.check), findsOneWidget);
  });
}
