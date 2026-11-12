import 'package:dio/dio.dart';

import '../../../domain/models/app_exception.dart';
import '../../../domain/models/session.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/jwt.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/auth_api_service.dart';
import '../../services/api/model/account_credentials_dto.dart';
import '../../services/api/model/refresh_token_request_dto.dart';
import '../../services/api/model/token_dto.dart';
import '../../services/google_identity_service.dart';
import '../../services/session_store.dart';
import 'auth_repository.dart';

/// [AuthRepository] backed by the Spring Boot `AuthController`.
class AuthRepositoryRemote implements AuthRepository {
  AuthRepositoryRemote({
    required AuthApiService api,
    required GoogleIdentityService googleIdentityService,
    required SessionStore sessionStore,
  }) : _api = api,
       _googleIdentityService = googleIdentityService,
       _sessionStore = sessionStore;

  final AuthApiService _api;
  final GoogleIdentityService _googleIdentityService;
  final SessionStore _sessionStore;

  @override
  Session? get currentSession => _sessionStore.session;

  @override
  bool get isAuthenticated => _sessionStore.session != null;

  @override
  Stream<Session?> get sessionChanges => _sessionStore.changes;

  @override
  bool get isGoogleSignInConfigured => _googleIdentityService.isConfigured;

  @override
  Future<void> initializeGoogleSignIn() => _googleIdentityService.initialize();

  @override
  Stream<String> get googleSignInWebIdTokens =>
      _googleIdentityService.webIdTokens;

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
      return Result.error(mapDioException(e, auth: true), stackTrace);
    } on Object catch (e, stackTrace) {
      return Result.error(UnknownException(e.toString()), stackTrace);
    }
  }

  @override
  Future<Result<Session?>> signInWithGoogle({String? idToken}) async {
    try {
      final credential = idToken ?? await _googleIdentityService.authenticate();
      if (credential == null) return const Result.ok(null);

      final token = await _api.signInWithGoogle({'credential': credential});
      final session = _toSession(token);
      await _sessionStore.save(session);
      return Result.ok(session);
    } on DioException catch (e, stackTrace) {
      return Result.error(mapDioException(e, auth: true), stackTrace);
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
}
