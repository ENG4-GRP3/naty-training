import 'package:dio/dio.dart';

/// Unauthenticated client for the backend's password-recovery endpoints.
class ForgotPasswordApiService {
  const ForgotPasswordApiService(this._dio);

  final Dio _dio;

  Future<void> requestCode(String email) async {
    await _dio.post<void>(
      '/forgotPassword/verifyMail/${Uri.encodeComponent(email)}',
    );
  }

  Future<void> verifyCode({required String email, required String code}) async {
    await _dio.post<void>(
      '/forgotPassword/verifyOtp/$code/${Uri.encodeComponent(email)}',
    );
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
    required String confirmPassword,
  }) async {
    await _dio.post<void>(
      '/forgotPassword/password/$code/${Uri.encodeComponent(email)}',
      data: {'password': password, 'confirmPassword': confirmPassword},
    );
  }
}
