import 'package:dio/dio.dart';

import '../../../domain/models/app_exception.dart';
import '../../../domain/models/session.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/jwt.dart';
import '../../../utils/result.dart';
import '../../services/api/auth_api_service.dart';
import '../../services/api/model/account_credentials_dto.dart';
import '../../services/api/model/refresh_token_request_dto.dart';
import '../../services/api/model/token_dto.dart';
import '../../services/session_store.dart';
import 'auth_repository.dart';

/// [AuthRepository] backed by the Spring Boot `AuthController`.
class AuthRepositoryRemote implements AuthRepository {
  AuthRepositoryRemote({
    required AuthApiService api,
    required SessionStore sessionStore,
  }) : _api = api,
       _sessionStore = sessionStore;

  final AuthApiService _api;
  final SessionStore _sessionStore;

  @override
  Session? get currentSession => _sessionStore.session;

  @override
  bool get isAuthenticated => _sessionStore.session != null;

  @override
  Stream<Session?> get sessionChanges => _sessionStore.changes;

  @override
  Future<Result<Session>> signIn({
    required String username,
    required String password,
  }) async {
    try {
      final token = await _api.signIn(
        AccountCredentialsDto(username: username, password: password),
      );
      final session = _toSession(token);
      await _sessionStore.save(session);
      return Result.ok(session);
    } on DioException catch (e, stackTrace) {
      return Result.error(_mapDioException(e), stackTrace);
    } on Object catch (e, stackTrace) {
      return Result.error(UnknownException(e.toString()), stackTrace);
    }
  }

  @override
  Future<Session?> refresh(String refreshToken) async {
    try {
      final token = await _api.refresh(
        RefreshTokenRequestDto(refreshToken: refreshToken),
      );
      final session = _toSession(token);
      await _sessionStore.save(session);
      return session;
    } on Object {
      // A failed refresh is not recoverable: the caller signs the user out.
      return null;
    }
  }

  @override
  Future<void> signOut() => _sessionStore.clear();

  /// The signin payload carries no authorities, so roles come from the JWT.
  Session _toSession(TokenDto token) =>
      token.toDomain(roles: UserRole.parseAll(Jwt.rolesOf(token.accessToken)));

  AppException _mapDioException(DioException e) {
    // An HTTP status is the most specific thing we know, so it wins whenever
    // the server answered at all — including when the body failed to parse and
    // Dio reported the failure as `unknown`.
    final status = e.response?.statusCode;
    if (status != null) {
      return switch (status) {
        // AuthController answers 403 for bad credentials, not 401.
        401 || 403 => const UnauthorizedException(),
        _ => ApiException(
          e.response?.statusMessage ?? 'Request failed.',
          statusCode: status,
        ),
      };
    }

    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout ||
      DioExceptionType.connectionError => const NetworkException(),
      DioExceptionType.badCertificate => const NetworkException(
        'The server certificate was rejected.',
      ),
      DioExceptionType.cancel => const UnknownException(
        'The request was cancelled.',
      ),
      DioExceptionType.badResponse ||
      DioExceptionType.unknown => const NetworkException(),
    };
  }
}
