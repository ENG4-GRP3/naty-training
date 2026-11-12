import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/ui/login/view_model/login_view_model.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late ProviderContainer container;

  setUp(() {
    authRepository = FakeAuthRepository();
    container = ProviderContainer.test(
      overrides: [authRepositoryProvider.overrideWithValue(authRepository)],
    );
  });
  tearDown(() => authRepository.dispose());

  LoginViewModel viewModel() => container.read(loginViewModelProvider.notifier);
  String? errorMessage() => container.read(loginViewModelProvider).errorMessage;

  test('starts idle with no error', () {
    final state = container.read(loginViewModelProvider);

    expect(state.isSubmitting, isFalse);
    expect(state.errorMessage, isNull);
  });

  test('blank fields are rejected without calling the API', () async {
    expect(
      await viewModel().signIn(username: '   ', password: 'correct'),
      isFalse,
    );
    expect(await viewModel().signIn(username: 'naty', password: '  '), isFalse);

    expect(authRepository.signInCount, 0);
    expect(errorMessage(), 'Preencha usuário e senha.');
  });

  test('valid credentials sign in and clear an earlier error', () async {
    await viewModel().signIn(username: 'naty', password: 'wrong');
    expect(errorMessage(), isNotNull);

    final signedIn = await viewModel().signIn(
      username: '  naty ',
      password: 'correct',
    );

    expect(signedIn, isTrue);
    expect(authRepository.currentSession?.username, 'naty');
    expect(errorMessage(), isNull);
  });

  test(
    'Google sign-in creates a session and clears an earlier error',
    () async {
      await viewModel().signIn(username: 'naty', password: 'wrong');
      expect(errorMessage(), isNotNull);

      final signedIn = await viewModel().signInWithGoogle();

      expect(signedIn, isTrue);
      expect(authRepository.googleSignInCount, 1);
      expect(authRepository.currentSession?.username, 'google@example.com');
      expect(errorMessage(), isNull);
    },
  );

  test('web Google ID token is sent to the repository', () async {
    final signedIn = await viewModel().signInWithGoogle(
      idToken: 'web-google-id-token',
    );

    expect(signedIn, isTrue);
    expect(authRepository.googleIdTokens, ['web-google-id-token']);
  });

  test('cancelling Google sign-in does not show an error', () async {
    authRepository.cancelGoogleSignIn = true;

    final signedIn = await viewModel().signInWithGoogle();

    expect(signedIn, isFalse);
    expect(authRepository.googleSignInCount, 1);
    expect(authRepository.currentSession, isNull);
    expect(errorMessage(), isNull);
  });

  test(
    'Google account rejection has a registration-specific message',
    () async {
      authRepository.failure = const UnauthorizedException();

      await viewModel().signInWithGoogle();

      expect(
        errorMessage(),
        'Não foi possível criar ou acessar sua conta Google.',
      );
    },
  );

  test('rejected credentials say so', () async {
    final signedIn = await viewModel().signIn(
      username: 'naty',
      password: 'wrong',
    );

    expect(signedIn, isFalse);
    expect(errorMessage(), 'Usuário ou senha inválidos.');
    expect(container.read(loginViewModelProvider).isSubmitting, isFalse);
  });

  test('an unreachable server is reported as a connection error', () async {
    authRepository.failure = const NetworkException();

    await viewModel().signIn(username: 'naty', password: 'correct');

    expect(errorMessage(), 'Erro ao conectar com o servidor.');
  });

  test('any other failure gets a generic message', () async {
    authRepository.failure = const ApiException('boom', statusCode: 500);

    await viewModel().signIn(username: 'naty', password: 'correct');

    expect(errorMessage(), 'Não foi possível entrar. Tente novamente.');
  });

  test('a second submit is ignored while the first is in flight', () async {
    authRepository.gate = Completer<void>();

    final first = viewModel().signIn(username: 'naty', password: 'correct');
    expect(container.read(loginViewModelProvider).isSubmitting, isTrue);

    expect(
      await viewModel().signIn(username: 'naty', password: 'correct'),
      isFalse,
    );
    expect(authRepository.signInCount, 1);

    authRepository.gate!.complete();
    expect(await first, isTrue);
    expect(container.read(loginViewModelProvider).isSubmitting, isFalse);
  });
}
