import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/utils/result.dart';
import 'package:training/ui/tasks/widgets/status_ribbon.dart';
import 'package:training/ui/tasks/widgets/task_action_bar.dart';
import 'package:training/ui/tasks/widgets/task_form_parts.dart';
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

  Future<void> pumpBoard(WidgetTester tester) async {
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
        child: const MaterialApp(home: TasksScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders all Kanban stages and components', (tester) async {
    await pumpBoard(tester);

    // Título e barra de ações
    expect(find.text('Tarefas'), findsOneWidget);
    expect(find.byType(TaskActionBar), findsOneWidget);
    expect(find.text('Filtrar'), findsOneWidget);
    expect(find.text('Adicionar'), findsOneWidget);

    // Card expandido inicial: filas e checklist de etapas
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
    await pumpBoard(tester);

    expect(find.text('Ensinar a filtrar'), findsNothing);
    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);

    await tester.ensureVisible(find.text('Ver mais'));
    await tester.tap(find.text('Ver mais'));
    await tester.pump();

    expect(find.text('Ensinar a filtrar'), findsOneWidget);
    expect(find.text('Ver menos'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
  });

  testWidgets('ticking a step shows at once and is saved', (tester) async {
    await pumpBoard(tester);

    await tester.tap(find.text('Ensinar a adicionar'));
    await tester.pump();

    // Optimistic: checked before the server answers
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.pumpAndSettle();

    final saved = taskRepository.writes.single;
    expect(saved.name, 'Gestão de tarefas');
    expect(saved.steps.first.done, isTrue);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('a step the server rejects is unticked and explained', (
    tester,
  ) async {
    await pumpBoard(tester);
    taskRepository.failure = const NetworkException();

    await tester.tap(find.text('Ensinar a adicionar'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.text('Erro ao conectar com o servidor.'), findsOneWidget);
  });

  testWidgets('Adicionar creates a task from the form', (tester) async {
    await pumpBoard(tester);

    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Nothing is sent without a name
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o nome da tarefa.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nome da tarefa'),
      'Treinar estoque',
    );
    await tester.tap(
      find.widgetWithText(DropdownButton<String>, 'Empresa atendida'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alfa Logística').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TaskFormAddButton));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Ex.: Ensinar a cadastrar'),
      'Contar produtos',
    );

    final analyst = find.descendant(
      of: find.byType(TaskFormListRow),
      matching: find.text('Analista'),
    );
    await tester.ensureVisible(analyst);
    await tester.tap(analyst);

    // While it is sent: spinner on Salvar and nothing left to edit
    taskRepository.gate = Completer<void>();
    await tester.tap(find.text('Salvar'));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(TaskFormFrame),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    final name = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Treinar estoque'),
    );
    expect(name.enabled, isFalse);

    taskRepository.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Salvar'), findsNothing);
    expect(find.text('Treinar estoque'), findsOneWidget);
  });

  testWidgets('Filtrar keeps only the chosen company', (tester) async {
    await pumpBoard(tester);

    await tester.tap(find.text('Filtrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alfa Logística'));
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    expect(find.text('Cadastro de empresas'), findsOneWidget);
    expect(find.text('Gestão de tarefas'), findsNothing);
  });

  testWidgets('a user who cannot create tasks gets no Adicionar', (
    tester,
  ) async {
    authRepository = FakeAuthRepository(
      session: sessionFor('Natália', role: UserRole.user),
    );
    await pumpBoard(tester);

    expect(find.text('Filtrar'), findsOneWidget);
    expect(find.text('Adicionar'), findsNothing);
  });

  testWidgets('a board that cannot load offers to try again', (tester) async {
    taskRepository = _FailingLoad();
    await pumpBoard(tester);

    expect(find.text('Erro ao conectar com o servidor.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });
}

class _FailingLoad extends FakeTaskRepository {
  @override
  Future<Result<List<Task>>> getTasks() async =>
      const Result.error(NetworkException());
}
