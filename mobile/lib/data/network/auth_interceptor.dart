import 'dart:async';

import 'package:dio/dio.dart';

import '../../domain/models/session.dart';
import '../services/session_store.dart';

/// Renews an expired session. Must be backed by a [Dio] that does *not* carry
/// this interceptor, so a failing refresh cannot recurse.
typedef TokenRefresher = Future<Session?> Function(String refreshToken);

/// Attaches the bearer token and transparently renews it on `401`.
///
/// `/auth/refresh` is called at most once per expiry, from either direction:
/// requests that hit `401` at the same moment await one shared future, and a
/// request that was still in flight when someone else renewed the session is
/// simply replayed with the token now held.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required SessionStore sessionStore,
    required TokenRefresher refresher,
    required Dio retryClient,
  }) : _sessionStore = sessionStore,
       _refresher = refresher,
       _retryClient = retryClient;

  final SessionStore _sessionStore;
  final TokenRefresher _refresher;
  final Dio _retryClient;

  Future<Session?>? _pendingRefresh;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _sessionStore.session?.accessToken;
    if (token != null && !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final session = _sessionStore.session;
    final isUnauthorized = err.response?.statusCode == 401;
    final alreadyRetried = err.requestOptions.extra[_retriedFlag] == true;

    if (!isUnauthorized || session == null || alreadyRetried) {
      return handler.next(err);
    }

    // The session may already have been renewed while this request was in
    // flight — replaying it is then enough, and asking for another token
    // would invalidate the one everybody else is using.
    final usedToken = _bearerOf(err.requestOptions);
    final renewed = usedToken != null && usedToken != session.accessToken
        ? session
        : await _refreshOnce(session.refreshToken);

    if (renewed == null) {
      await _sessionStore.clear();
      return handler.next(err);
    }

    try {
      final options = err.requestOptions
        ..extra[_retriedFlag] = true
        ..headers['Authorization'] = 'Bearer ${renewed.accessToken}';
      final response = await _retryClient.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<Session?> _refreshOnce(String refreshToken) {
    return _pendingRefresh ??= _refresher(refreshToken).whenComplete(() {
      _pendingRefresh = null;
    });
  }

  static String? _bearerOf(RequestOptions options) {
    final header = options.headers['Authorization'];
    return header is String && header.startsWith(_bearerPrefix)
        ? header.substring(_bearerPrefix.length)
        : null;
  }

  static const _bearerPrefix = 'Bearer ';
  static const _retriedFlag = 'auth_retry';
}
