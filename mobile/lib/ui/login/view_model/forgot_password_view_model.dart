import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../ui/core/error_message.dart';
import '../../../utils/result.dart';

enum ForgotPasswordStep { email, code, newPassword, complete }

class ForgotPasswordState {
  const ForgotPasswordState({
    this.step = ForgotPasswordStep.email,
    this.email = '',
    this.code = '',
    this.isSubmitting = false,
    this.errorMessage,
    this.infoMessage,
  });

  final ForgotPasswordStep step;
  final String email;
  final String code;
  final bool isSubmitting;
  final String? errorMessage;
  final String? infoMessage;
}

class ForgotPasswordViewModel extends Notifier<ForgotPasswordState> {
  @override
  ForgotPasswordState build() => const ForgotPasswordState();

  Future<bool> requestCode(String email) async {
    final normalizedEmail = email.trim();
    if (!_isValidEmail(normalizedEmail)) {
      state = const ForgotPasswordState(
        errorMessage: 'Informe um e-mail válido.',
      );
      return false;
    }

    final currentStep = state.step;
    state = ForgotPasswordState(email: normalizedEmail, isSubmitting: true);
    final result = await ref
        .read(forgotPasswordRepositoryProvider)
        .requestCode(normalizedEmail);

    state = switch (result) {
      Ok() => ForgotPasswordState(
        step: ForgotPasswordStep.code,
        email: normalizedEmail,
        infoMessage: 'Se o e-mail estiver cadastrado, enviaremos um código.',
      ),
      Error(:final error) => ForgotPasswordState(
        step: currentStep == ForgotPasswordStep.code
            ? ForgotPasswordStep.code
            : ForgotPasswordStep.email,
        email: normalizedEmail,
        errorMessage: errorMessageFor(error),
      ),
    };
    return result.isOk;
  }

  Future<bool> verifyCode(String code) async {
    final normalizedCode = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(normalizedCode)) {
      state = ForgotPasswordState(
        step: ForgotPasswordStep.code,
        email: state.email,
        errorMessage: 'Informe o código de 6 dígitos.',
      );
      return false;
    }

    final email = state.email;
    state = ForgotPasswordState(
      step: ForgotPasswordStep.code,
      email: email,
      code: normalizedCode,
      isSubmitting: true,
    );
    final result = await ref
        .read(forgotPasswordRepositoryProvider)
        .verifyCode(email: email, code: normalizedCode);

    state = switch (result) {
      Ok() => ForgotPasswordState(
        step: ForgotPasswordStep.newPassword,
        email: email,
        code: normalizedCode,
      ),
      Error(:final error) => ForgotPasswordState(
        step: ForgotPasswordStep.code,
        email: email,
        errorMessage: errorMessageFor(error),
      ),
    };
    return result.isOk;
  }

  Future<bool> resetPassword({
    required String password,
    required String confirmPassword,
  }) async {
    if (password.length < 8) {
      state = ForgotPasswordState(
        step: ForgotPasswordStep.newPassword,
        email: state.email,
        code: state.code,
        errorMessage: 'A senha deve ter pelo menos 8 caracteres.',
      );
      return false;
    }
    if (password != confirmPassword) {
      state = ForgotPasswordState(
        step: ForgotPasswordStep.newPassword,
        email: state.email,
        code: state.code,
        errorMessage: 'As senhas não coincidem.',
      );
      return false;
    }

    final email = state.email;
    final code = state.code;
    state = ForgotPasswordState(
      step: ForgotPasswordStep.newPassword,
      email: email,
      code: code,
      isSubmitting: true,
    );
    final result = await ref
        .read(forgotPasswordRepositoryProvider)
        .resetPassword(
          email: email,
          code: code,
          password: password,
          confirmPassword: confirmPassword,
        );

    state = switch (result) {
      Ok() => ForgotPasswordState(
        step: ForgotPasswordStep.complete,
        email: email,
      ),
      Error(:final error) => ForgotPasswordState(
        step: ForgotPasswordStep.newPassword,
        email: email,
        code: code,
        errorMessage: errorMessageFor(error),
      ),
    };
    return result.isOk;
  }

  void back() {
    state = switch (state.step) {
      ForgotPasswordStep.email => state,
      ForgotPasswordStep.code => const ForgotPasswordState(),
      ForgotPasswordStep.newPassword => ForgotPasswordState(
        step: ForgotPasswordStep.code,
        email: state.email,
        code: state.code,
      ),
      ForgotPasswordStep.complete => state,
    };
  }

  static bool _isValidEmail(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
}

final forgotPasswordViewModelProvider =
    NotifierProvider.autoDispose<ForgotPasswordViewModel, ForgotPasswordState>(
      ForgotPasswordViewModel.new,
    );
