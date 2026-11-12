import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/forgot_password_api_service.dart';

abstract interface class ForgotPasswordRepository {
  Future<Result<void>> requestCode(String email);

  Future<Result<void>> verifyCode({
    required String email,
    required String code,
  });

  Future<Result<void>> resetPassword({
    required String email,
    required String code,
    required String password,
    required String confirmPassword,
  });
}

class ForgotPasswordRepositoryRemote implements ForgotPasswordRepository {
  const ForgotPasswordRepositoryRemote({required ForgotPasswordApiService api})
    : _api = api;

  final ForgotPasswordApiService _api;

  @override
  Future<Result<void>> requestCode(String email) =>
      guardApiCall(() => _api.requestCode(email));

  @override
  Future<Result<void>> verifyCode({
    required String email,
    required String code,
  }) => guardApiCall(() => _api.verifyCode(email: email, code: code));

  @override
  Future<Result<void>> resetPassword({
    required String email,
    required String code,
    required String password,
    required String confirmPassword,
  }) => guardApiCall(
    () => _api.resetPassword(
      email: email,
      code: code,
      password: password,
      confirmPassword: confirmPassword,
    ),
  );
}
