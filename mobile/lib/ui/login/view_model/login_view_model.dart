import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../data/repositories/auth/auth_repository.dart';
import '../../../domain/models/app_exception.dart';
import '../../../utils/result.dart';
import 'login_state.dart';

/// ViewModel for [LoginScreen].
class LoginViewModel extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  bool get isGoogleSignInConfigured => _repository.isGoogleSignInConfigured;

  /// Signs in and reports whether it worked, so the View can navigate. On
  /// failure the reason is left in [LoginState.errorMessage].
  Future<bool> signIn({
    required String username,
    required String password,
  }) async {
    if (state.isSubmitting) return false;

    // Same validation as the web login: blank-looking fields are rejected,
    // but the password itself is sent untrimmed.
    final name = username.trim();
    if (name.isEmpty || password.trim().isEmpty) {
      state = const LoginState(errorMessage: 'Preencha usuário e senha.');
      return false;
    }

    state = const LoginState(isSubmitting: true);
    final result = await _repository.signIn(username: name, password: password);

    state = switch (result) {
      Ok() => const LoginState(),
      Error(:final error) => LoginState(errorMessage: _messageFor(error)),
    };
    return result.isOk;
  }

  Future<bool> signInWithGoogle({String? idToken}) async {
    if (state.isSubmitting) return false;

    state = const LoginState(isSubmitting: true);
    final result = await _repository.signInWithGoogle(idToken: idToken);

    state = switch (result) {
      Ok() => const LoginState(),
      Error(:final error) => LoginState(
        errorMessage: _messageFor(error, google: true),
      ),
    };
    return switch (result) {
      Ok(value: final session) => session != null,
      Error() => false,
    };
  }

  static String _messageFor(Object error, {bool google = false}) =>
      switch (error) {
        UnauthorizedException() when google =>
          'Não foi possível criar ou acessar sua conta Google.',
        UnauthorizedException() => 'Usuário ou senha inválidos.',
        NetworkException() => 'Erro ao conectar com o servidor.',
        _ => 'Não foi possível entrar. Tente novamente.',
      };
}

final loginViewModelProvider = NotifierProvider<LoginViewModel, LoginState>(
  LoginViewModel.new,
);
