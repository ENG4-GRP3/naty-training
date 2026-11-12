import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/account_credentials_dto.dart';
import 'model/refresh_token_request_dto.dart';
import 'model/token_dto.dart';

part 'auth_api_service.g.dart';

/// Typed client for the backend `AuthController`.
@RestApi()
abstract class AuthApiService {
  factory AuthApiService(Dio dio, {String? baseUrl}) = _AuthApiService;

  @POST('/auth/signin')
  Future<TokenDto> signIn(@Body() AccountCredentialsDto credentials);

  @POST('/auth/google')
  Future<TokenDto> signInWithGoogle(@Body() Map<String, String> credential);

  @POST('/auth/refresh')
  Future<TokenDto> refresh(@Body() RefreshTokenRequestDto request);
}
