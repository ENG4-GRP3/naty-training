import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/auth/forgot_password_repository.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/routing/routes.dart';
import 'package:training/ui/core/themes/app_theme.dart';
import 'package:training/ui/login/widgets/forgot_password_screen.dart';
import 'package:training/utils/result.dart';

class _FakeForgotPasswordRepository implements ForgotPasswordRepository {
  AppException? failure;
  final requestedEmails = <String>[];
  final verifiedCodes = <({String email, String code})>[];
  final resetRequests =
      <
        ({String email, String code, String password, String confirmPassword})
      >[];

  @override
  Future<Result<void>> requestCode(String email) async {
    requestedEmails.add(email);
    if (failure case final error?) return Result.error(error);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> verifyCode({
    required String email,
    required String code,
  }) async {
    verifiedCodes.add((email: email, code: code));
    if (failure case final error?) return Result.error(error);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> resetPassword({
    required String email,
    required String code,
    required String password,
    required String confirmPassword,
  }) async {
    resetRequests.add((
      email: email,
      code: code,
      password: password,
      confirmPassword: confirmPassword,
    ));
    if (failure case final error?) return Result.error(error);
    return const Result.ok(null);
  }
}

void main() {
  late _FakeForgotPasswordRepository repository;

  setUp(() => repository = _FakeForgotPasswordRepository());

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          forgotPasswordRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          initialRoute: '/forgot-password-test',
          routes: {
            Routes.login: (_) => const Scaffold(body: Text('login screen')),
            '/forgot-password-test': (_) => const ForgotPasswordScreen(),
          },
        ),
      ),
    );
  }

  testWidgets('requests code, verifies it and resets the password', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Recuperar senha'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'user@example.com');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(repository.requestedEmails, ['user@example.com']);
    expect(find.textContaining('user@example.com'), findsOneWidget);
    expect(find.text('Verificar código'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.tap(find.text('Verificar código'));
    await tester.pumpAndSettle();

    expect(repository.verifiedCodes, [
      (email: 'user@example.com', code: '123456'),
    ]);
    expect(find.text('Redefinir senha'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'new-password');
    await tester.enterText(fields.at(1), 'new-password');
    await tester.tap(find.text('Redefinir senha'));
    await tester.pumpAndSettle();

    expect(repository.resetRequests, [
      (
        email: 'user@example.com',
        code: '123456',
        password: 'new-password',
        confirmPassword: 'new-password',
      ),
    ]);
    expect(find.text('Senha redefinida com sucesso.'), findsOneWidget);

    await tester.tap(find.text('Voltar para entrar'));
    await tester.pumpAndSettle();
    expect(find.text('login screen'), findsOneWidget);
    expect(find.byType(ForgotPasswordScreen), findsNothing);
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
    );
  });

  testWidgets('rejects invalid email before calling the backend', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextFormField), 'not-an-email');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(repository.requestedEmails, isEmpty);
    expect(find.text('Informe um e-mail válido'), findsOneWidget);
  });

  testWidgets('back button returns to login when recovery has no prior route', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('login screen'), findsOneWidget);
    expect(find.byType(ForgotPasswordScreen), findsNothing);
  });

  testWidgets('back button returns to the previous recovery step', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.enterText(find.byType(TextFormField), 'user@example.com');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('E-mail'), findsOneWidget);
    expect(find.text('Enviar código'), findsOneWidget);
  });

  testWidgets('shows backend request errors', (tester) async {
    repository.failure = const ApiException('E-mail não encontrado');
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextFormField), 'user@example.com');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(find.text('E-mail não encontrado'), findsOneWidget);
  });
}
