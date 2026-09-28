import 'dart:async';

import 'package:training/data/repositories/auth/auth_repository.dart';
import 'package:training/data/repositories/system/backend_status_repository.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/session.dart';
import 'package:training/utils/result.dart';

/// Canned [BackendStatusRepository] whose answer each test decides up front.
class FakeBackendStatusRepository implements BackendStatusRepository {
  FakeBackendStatusRepository(this.response);

  Result<String> response;
  int pingCount = 0;

  /// Completed by the test to control when [ping] returns.
  Completer<void>? gate;

  @override
  Future<Result<String>> ping() async {
    pingCount++;
    if (gate != null) await gate!.future;
    return response;
  }
}

/// Accepts any username with the password `correct`.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({Session? session}) : _session = session;

  final _controller = StreamController<Session?>.broadcast();
  Session? _session;

  int signInCount = 0;

  /// Completed by the test to control when [signIn] returns.
  Completer<void>? gate;

  /// When set, every sign-in fails with this instead.
  AppException? failure;

  @override
  Session? get currentSession => _session;

  @override
  bool get isAuthenticated => _session != null;

  @override
  Stream<Session?> get sessionChanges => _controller.stream;

  @override
  Future<Result<Session>> signIn({
    required String username,
    required String password,
  }) async {
    signInCount++;
    if (gate != null) await gate!.future;
    if (failure != null) return Result.error(failure!);
    if (password != 'correct') {
      return const Result.error(UnauthorizedException());
    }
    final session = Session(
      username: username,
      accessToken: 'access',
      refreshToken: 'refresh',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    _session = session;
    _controller.add(session);
    return Result.ok(session);
  }

  @override
  Future<Session?> refresh(String refreshToken) async => _session;

  @override
  Future<void> signOut() async {
    _session = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
