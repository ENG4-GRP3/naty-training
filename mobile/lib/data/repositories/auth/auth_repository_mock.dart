import '../../../domain/models/session.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/result.dart';
import '../../services/session_store.dart';
import 'auth_repository.dart';

/// [AuthRepository] that accepts any username and password, for while the
/// app does not consume the API. Sessions still go through [SessionStore], so
/// sign-out and session changes behave exactly as with the real one.
///
/// Signing in as "admin" or "supervisor" gives that role; anyone else is a USER.
class AuthRepositoryMock implements AuthRepository {
  AuthRepositoryMock({
    required SessionStore sessionStore,
    this.latency = const Duration(milliseconds: 600),
  }) : _sessionStore = sessionStore;

  final SessionStore _sessionStore;
  final Duration latency;

  // Long enough that nothing ever tries to renew it
  static const _lifetime = Duration(days: 30);

  @override
  Session? get currentSession => _sessionStore.session;

  @override
  bool get isAuthenticated => _sessionStore.session != null;

  @override
  Stream<Session?> get sessionChanges => _sessionStore.changes;

  @override
  bool get isGoogleSignInConfigured => true;

  @override
  Future<void> initializeGoogleSignIn() async {}

  @override
  Stream<String> get googleSignInWebIdTokens => const Stream.empty();

  @override
  Future<Result<Session>> signIn({
    required String username,
    required String password,
  }) async {
    await Future<void>.delayed(latency);
    final session = _sessionFor(username);
    await _sessionStore.save(session);
    return Result.ok(session);
  }

  @override
  Future<Result<Session?>> signInWithGoogle({String? idToken}) async {
    await Future<void>.delayed(latency);
    final session = _sessionFor('google@example.com');
    await _sessionStore.save(session);
    return Result.ok(session);
  }

  @override
  Future<Session?> refresh(String refreshToken) async {
    final current = _sessionStore.session;
    if (current == null) return null;
    final session = _sessionFor(current.username);
    await _sessionStore.save(session);
    return session;
  }

  @override
  Future<void> signOut() => _sessionStore.clear();

  Session _sessionFor(String username) => Session(
    username: username,
    accessToken: 'mock-access-token',
    refreshToken: 'mock-refresh-token',
    expiresAt: DateTime.now().add(_lifetime),
    roles: {?UserRole.fromAuthority(username)},
  );
}
