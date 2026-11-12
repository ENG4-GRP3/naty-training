import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/routing/routes.dart';
import 'package:training/ui/core/themes/app_theme.dart';
import 'package:training/ui/login/widgets/login_screen.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;

  setUp(() {
    authRepository = FakeAuthRepository();
  });
  tearDown(() => authRepository.dispose());

  Future<void> pumpLogin(WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(authRepository)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LoginScreen(),
            routes: {
              Routes.dashboard: (_) => const Text('dashboard stub'),
              Routes.forgotPassword: (_) => const Text('forgot password stub'),
            },
          ),
        ),
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  final usernameField = find.byType(TextField).first;
  final passwordField = find.byType(TextField).last;

  Future<void> fillIn(WidgetTester tester, {required String password}) async {
    await tester.enterText(usernameField, 'naty');
    await tester.enterText(passwordField, password);
  }

  testWidgets('shows the branded login fields and sign-in options', (
    tester,
  ) async {
    await pumpLogin(tester);

    expect(find.text('Usuário'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Esqueci a senha'), findsOneWidget);
    expect(find.text('ou'), findsOneWidget);
    expect(find.text('Entrar com o Google'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('hides Google sign-in when it is not configured', (tester) async {
    authRepository.googleSignInConfigured = false;
    await pumpLogin(tester);

    expect(find.text('Entrar com o Google'), findsNothing);
  });

  testWidgets('Google registration replaces the stack with the dashboard', (
    tester,
  ) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Entrar com o Google'));
    await tester.pumpAndSettle();

    expect(authRepository.googleSignInCount, 1);
    expect(find.text('dashboard stub'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('password recovery has a large centered tap target', (
    tester,
  ) async {
    await pumpLogin(tester);

    final recoveryButton = find.ancestor(
      of: find.text('Esqueci a senha'),
      matching: find.byType(TextButton),
    );
    final buttonRect = tester.getRect(recoveryButton);
    final passwordFieldRect = tester.getRect(passwordField);

    expect(buttonRect.height, greaterThanOrEqualTo(48));
    expect(
      (buttonRect.center.dy - passwordFieldRect.center.dy).abs(),
      lessThanOrEqualTo(4),
    );

    await tester.tap(recoveryButton);
    await tester.pumpAndSettle();
    expect(authRepository.signInCount, 0);
    expect(find.text('forgot password stub'), findsOneWidget);
  });

  testWidgets('submitting empty fields asks for both', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Preencha usuário e senha.'), findsOneWidget);
    expect(authRepository.signInCount, 0);
  });

  testWidgets('a wrong password shows the error and stays here', (
    tester,
  ) async {
    await pumpLogin(tester);

    await fillIn(tester, password: 'wrong');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Usuário ou senha inválidos.'), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('signing in replaces the stack with the dashboard', (
    tester,
  ) async {
    await pumpLogin(tester);

    await fillIn(tester, password: 'correct');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('dashboard stub'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
    );
  });

  testWidgets('the keyboard action on the password field submits', (
    tester,
  ) async {
    await pumpLogin(tester);

    await fillIn(tester, password: 'correct');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('dashboard stub'), findsOneWidget);
  });

  testWidgets('the form is locked while signing in', (tester) async {
    authRepository.gate = Completer<void>();
    await pumpLogin(tester);

    await fillIn(tester, password: 'correct');
    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Entrar'), findsNothing);
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.enabled, isFalse);
    }

    authRepository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('dashboard stub'), findsOneWidget);
  });

  testWidgets('the eye button reveals and hides the password', (tester) async {
    await pumpLogin(tester);

    bool obscured() => tester.widget<TextField>(passwordField).obscureText;
    expect(obscured(), isTrue);

    await tester.tap(find.byTooltip('Mostrar senha'));
    await tester.pump();
    expect(obscured(), isFalse);

    await tester.tap(find.byTooltip('Ocultar senha'));
    await tester.pump();
    expect(obscured(), isTrue);
  });
}
