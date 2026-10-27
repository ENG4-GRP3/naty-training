import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/ui/profile/widgets/change_password_screen.dart';

import '../../support/fakes.dart';

void main() {
  late FakeMeRepository meRepository;

  setUp(() => meRepository = FakeMeRepository());

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    // Opened on top of another page, like from Perfil, so it can close
    await tester.pumpWidget(
      ProviderScope(
        overrides: [meRepositoryProvider.overrideWithValue(meRepository)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ChangePasswordScreen(),
                  ),
                ),
                child: const Text('Perfil'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
  }

  Future<void> fill(
    WidgetTester tester, {
    required String current,
    required String next,
    String? confirm,
  }) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), current);
    await tester.enterText(fields.at(1), next);
    await tester.enterText(fields.at(2), confirm ?? next);
    await tester.tap(find.text('Redefinir Senha'));
    await tester.pumpAndSettle();
  }

  testWidgets('a correct current password changes it and closes', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fill(tester, current: 'senhaAtual1', next: 'novaSenha123');

    expect(meRepository.newPasswords, ['novaSenha123']);
    expect(find.byType(ChangePasswordScreen), findsNothing);
    expect(find.text('Senha alterada com sucesso!'), findsOneWidget);
  });

  testWidgets('a wrong current password shows the server reason', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fill(tester, current: 'errada', next: 'novaSenha123');

    expect(find.text('Senha atual incorreta'), findsOneWidget);
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
    expect(meRepository.newPasswords, isEmpty);
  });

  testWidgets('the form checks the confirmation before calling the API', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fill(
      tester,
      current: 'senhaAtual1',
      next: 'novaSenha123',
      confirm: 'outraSenha123',
    );

    expect(find.text('As senhas não coincidem'), findsOneWidget);
    expect(meRepository.newPasswords, isEmpty);
  });
}
