import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/ui/department/widgets/departments_screen.dart';
import 'package:training/ui/user/widgets/users_screen.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeDepartmentRepository repository;

  setUp(() => repository = FakeDepartmentRepository());
  tearDown(() => authRepository.dispose());

  Future<void> pump(
    WidgetTester tester, {
    UserRole role = UserRole.admin,
    Widget home = const DepartmentsScreen(),
    Size size = const Size(1080, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    authRepository = FakeAuthRepository(
      session: sessionFor('Natália', role: role),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          departmentRepositoryProvider.overrideWithValue(repository),
          personRepositoryProvider.overrideWithValue(FakePersonRepository()),
          taskRepositoryProvider.overrideWithValue(FakeTaskRepository()),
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

  final nameField = find.widgetWithText(TextField, 'Nome da fila');

  testWidgets('lists the queues with how much each is used', (tester) async {
    await pump(tester);

    expect(find.text('Suporte'), findsOneWidget);
    expect(find.text('2 membros · nenhuma tarefa atribuída'), findsOneWidget);
    expect(
      find.text('Nenhum membro · nenhuma tarefa atribuída'),
      findsOneWidget, // Comercial
    );
  });

  testWidgets('creates a queue', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Nova'));
    await tester.pumpAndSettle();
    await tester.enterText(nameField, 'Vendas');
    await tester.tap(find.text('Criar fila'));
    await tester.pumpAndSettle();

    expect(repository.saves.single, (id: null, name: 'Vendas'));
    expect(nameField, findsNothing);
    expect(find.text('Vendas'), findsOneWidget);
  });

  testWidgets('a bad name is explained before anything is sent', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Nova'));
    await tester.pumpAndSettle();
    await tester.enterText(nameField, 'Vendas, Balcão');
    await tester.tap(find.text('Criar fila'));
    await tester.pump();

    expect(find.text('O nome da fila não pode ter vírgula.'), findsOneWidget);
    expect(repository.saves, isEmpty);
  });

  testWidgets('a name in use keeps the form open with the reason', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Nova'));
    await tester.pumpAndSettle();
    await tester.enterText(nameField, 'suporte');
    await tester.tap(find.text('Criar fila'));
    await tester.pumpAndSettle();

    expect(find.text('Já existe uma fila com o nome suporte'), findsOneWidget);
    expect(nameField, findsOneWidget);
  });

  testWidgets('tapping a queue renames it', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Suporte'));
    await tester.pumpAndSettle();
    expect(find.text('Editar fila'), findsOneWidget);
    await tester.enterText(nameField, 'Atendimento');
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();

    expect(repository.saves.single, (
      id: 'department-Suporte',
      name: 'Atendimento',
    ));
    expect(find.text('Atendimento'), findsOneWidget);
    expect(find.text('Suporte'), findsNothing);
  });

  testWidgets('deleting asks first, saying who leaves the queue', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byTooltip('Excluir Suporte'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('2 pessoas deixarão de fazer parte dela.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.deleted, isEmpty);

    await tester.tap(find.byTooltip('Excluir Suporte'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(repository.deleted, ['department-Suporte']);
    expect(find.text('Suporte'), findsNothing);
    expect(find.text('A fila Suporte foi excluída.'), findsOneWidget);
  });

  testWidgets('a queue the server keeps comes back with the reason', (
    tester,
  ) async {
    repository.failure = const ApiException(
      'A fila Suporte tem 1 tarefa atribuída a ela.',
      statusCode: 409,
    );
    await pump(tester);

    await tester.tap(find.byTooltip('Excluir Suporte'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(find.text('Suporte'), findsOneWidget);
    expect(
      find.text('A fila Suporte tem 1 tarefa atribuída a ela.'),
      findsOneWidget,
    );
  });

  testWidgets('a search that finds nothing says so', (tester) async {
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma fila encontrada.'), findsOneWidget);

    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.text('Suporte'), findsOneWidget);
  });

  testWidgets('a supervisor who gets here only reads', (tester) async {
    await pump(tester, role: UserRole.supervisor);

    expect(find.text('Suporte'), findsOneWidget);
    expect(find.text('Nova'), findsNothing);
    expect(find.byTooltip('Excluir Suporte'), findsNothing);
    await tester.tap(find.text('Suporte'));
    await tester.pumpAndSettle();
    expect(find.text('Editar fila'), findsNothing);
  });

  testWidgets('an admin opens it from Usuários, and Back returns', (
    tester,
  ) async {
    await pump(tester, home: const UsersScreen());

    await tester.tap(find.text('Filas'));
    await tester.pumpAndSettle();
    expect(find.byType(DepartmentsScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(DepartmentsScreen), findsNothing);
    expect(find.text('Filas'), findsOneWidget);
  });

  testWidgets('fits a 320 px wide phone', (tester) async {
    await pump(tester, size: const Size(640, 1280));

    await tester.tap(find.text('Suporte'));
    await tester.pumpAndSettle();

    expect(find.text('Editar fila'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final role in [UserRole.supervisor, UserRole.user]) {
    testWidgets('${role.name} has no way in from Usuários', (tester) async {
      await pump(tester, role: role, home: const UsersScreen());

      expect(find.text('Filas'), findsNothing);
    });
  }
}
