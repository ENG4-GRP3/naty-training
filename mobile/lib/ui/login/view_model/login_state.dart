import 'package:freezed_annotation/freezed_annotation.dart';

part 'login_state.freezed.dart';

@freezed
abstract class LoginState with _$LoginState {
  const factory LoginState({
    @Default(false) bool isSubmitting,

    /// Why the last attempt failed, worded for the user.
    String? errorMessage,
  }) = _LoginState;
}
