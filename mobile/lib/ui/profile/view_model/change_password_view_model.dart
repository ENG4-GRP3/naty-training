import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';

/// State of the Alterar Senha form.
class ChangePasswordState {
  const ChangePasswordState({this.isSubmitting = false, this.errorMessage});

  final bool isSubmitting;

  /// Why the last attempt failed, e.g. the server's "Senha atual incorreta".
  final String? errorMessage;
}

class ChangePasswordViewModel extends Notifier<ChangePasswordState> {
  @override
  ChangePasswordState build() => const ChangePasswordState();

  /// Reports whether the password changed, so the View can close. The form
  /// checks length and confirmation; the server checks the current password.
  Future<bool> submit({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (state.isSubmitting) return false;
    state = const ChangePasswordState(isSubmitting: true);

    final result = await ref
        .read(meRepositoryProvider)
        .changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );

    state = switch (result) {
      Ok() => const ChangePasswordState(),
      Error(:final error) => ChangePasswordState(
        errorMessage: errorMessageFor(error),
      ),
    };
    return result.isOk;
  }
}

final changePasswordViewModelProvider =
    NotifierProvider.autoDispose<ChangePasswordViewModel, ChangePasswordState>(
      ChangePasswordViewModel.new,
    );
