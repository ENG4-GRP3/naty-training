import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/auth/forgot_password_repository.dart';
import 'package:training/data/services/api/forgot_password_api_service.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  final adapter = FakeHttpAdapter((_) => FakeResponse(200, 'OK'));
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'))
    ..httpClientAdapter = adapter;
  final repository = ForgotPasswordRepositoryRemote(
    api: ForgotPasswordApiService(dio),
  );

  tearDown(adapter.requests.clear);

  test('requests an OTP using the encoded email path', () async {
    final result = await repository.requestCode('user@example.com');

    expect(result.isOk, isTrue);
    expect(
      adapter.requests.single.path,
      '/forgotPassword/verifyMail/user%40example.com',
    );
    expect(adapter.requests.single.method, 'POST');
  });

  test(
    'verifies OTP and resets password through the backend endpoints',
    () async {
      await repository.verifyCode(email: 'user@example.com', code: '123456');
      await repository.resetPassword(
        email: 'user@example.com',
        code: '123456',
        password: 'new-password',
        confirmPassword: 'new-password',
      );

      expect(adapter.requests.map((request) => request.path), [
        '/forgotPassword/verifyOtp/123456/user%40example.com',
        '/forgotPassword/password/123456/user%40example.com',
      ]);
      expect(adapter.requests.last.data, {
        'password': 'new-password',
        'confirmPassword': 'new-password',
      });
    },
  );
}
