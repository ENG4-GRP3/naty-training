import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/ui/user/widgets/user_form_sheet.dart';
import 'package:training/ui/user/widgets/users_screen.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakePersonRepository repository;

  setUp(() => repository = FakePersonRepository());
  tearDown(() => authRepository.dispose());

  Future<void> pumpUsers(WidgetTester tester, UserRole role) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    authRepository = FakeAuthRepository(
      session: sessionFor('Natália', role: role),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          personRepositoryProvider.overrideWithValue(repository),
          taskRepositoryProvider.overrideWithValue(FakeTaskRepository()),
          lookupRepositoryProvider.overrideWithValue(
            LookupRepositoryMock(latency: Duration.zero),
          ),
        ],
        child: const MaterialApp(home: UsersScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists people with their role, queues and situation', (
    tester,
  ) async {
    await pumpUsers(tester, UserRole.admin);

    expect(find.text('Marina'), findsOneWidget);
    expect(find.text('Supervisor'), findsOneWidget);
    expect(find.text('Administrador'), findsNWidgets(2)); // role and queue
    expect(find.text('Suporte'), findsNWidgets(2));
    expect(find.text('(45) 3333-0004 · rafael@naty.com.br'), findsOneWidget);
    expect(find.text('Ativo'), findsNWidgets(4));
  });

  testWidgets('an admin creates someone with a role and queues', (
    tester,
  ) async {
    await pumpUsers(tester, UserRole.admin);

    await tester.tap(find.text('Novo'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(UserFormSheet),
        matching: find.text('Filas'),
      ),
      findsOneWidget,
    );

    await tester.enterText(find.widgetWithText(TextField, 'Nome'), 'Maria');
    await tester.enterText(find.widgetWithText(TextField, 'Senha'), 'segredo1');
    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'maria@naty.com.br',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Telefone com DDD'),
      '45999990000',
    );
    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Comercial'));
    await tester.tap(find.widgetWithText(FilterChip, 'Comercial'));
    await tester.ensureVisible(find.text('Criar usuário'));
    await tester.tap(find.text('Criar usuário'));
    await tester.pumpAndSettle();

    final saved = repository.drafts.single.draft;
    expect(saved.role, UserRole.user);
    expect(saved.queueIds, ['department-Comercial']);
    expect(find.text('Maria'), findsOneWidget);
    expect(find.text('Comercial'), findsOneWidget);
  });

  testWidgets('a missing field is explained before anything is sent', (
    tester,
  ) async {
    await pumpUsers(tester, UserRole.admin);

    await tester.tap(find.text('Novo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nome'), 'Maria');
    await tester.ensureVisible(find.text('Criar usuário'));
    await tester.tap(find.text('Criar usuário'));
    await tester.pump();

    expect(
      find.text('Nome, email, telefone e senha são obrigatórios.'),
      findsOneWidget,
    );
    expect(repository.drafts, isEmpty);
  });

  testWidgets('a supervisor edits details but not roles or queues', (
    tester,
  ) async {
    await pumpUsers(tester, UserRole.supervisor);

    await tester.tap(find.text('Carlos'));
    await tester.pumpAndSettle();
    expect(find.text('Editar usuário'), findsOneWidget);
    expect(find.text('Perfil'), findsNothing);
    expect(find.text('Filas'), findsNothing);

    await tester.tap(find.text('Inativo'));
    await tester.ensureVisible(find.text('Salvar alterações'));
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();

    final saved = repository.drafts.single;
    expect(saved.id, 'person-Carlos');
    expect(saved.draft.active, isFalse);
    // Left alone, so the server keeps them
    expect(saved.draft.role, isNull);
    expect(saved.draft.queueIds, isNull);
  });

  testWidgets('deleting asks first, then removes the person', (tester) async {
    await pumpUsers(tester, UserRole.admin);

    await tester.tap(find.text('Rafael'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Excluir usuário'));
    await tester.tap(find.text('Excluir usuário'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Deseja excluir o usuário "Rafael"'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(repository.deleted, ['person-Rafael']);
    expect(find.text('Rafael'), findsNothing);
  });

  // The shell gives a USER no such tab; this is the screen's own check
  testWidgets('without a managing role nothing can be edited', (tester) async {
    await pumpUsers(tester, UserRole.user);

    expect(find.text('Carlos'), findsOneWidget);
    expect(find.text('Novo'), findsNothing);

    await tester.tap(find.text('Carlos'));
    await tester.pumpAndSettle();
    expect(find.text('Editar usuário'), findsNothing);
  });

  testWidgets('tapping a counter filters by situation', (tester) async {
    await pumpUsers(tester, UserRole.admin);

    await tester.tap(find.bySemanticsLabel('Filtrar: Inativos, 0'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum usuário encontrado.'), findsOneWidget);
  });
}
