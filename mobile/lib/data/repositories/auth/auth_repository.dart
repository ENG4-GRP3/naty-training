import '../../../domain/models/session.dart';
import '../../../utils/result.dart';

/// Owns authentication state for the whole app.
///
/// ViewModels depend on this interface, never on Dio or Retrofit, which keeps
/// them testable with a fake implementation.
abstract interface class AuthRepository {
  /// The active session, or `null` when signed out.
  Session? get currentSession;

  bool get isAuthenticated;

  /// Emits on sign-in, token refresh and sign-out.
  Stream<Session?> get sessionChanges;

  bool get isGoogleSignInConfigured;

  Future<void> initializeGoogleSignIn();

  Stream<String> get googleSignInWebIdTokens;

  Future<Result<Session>> signIn({
    required String username,
    required String password,
  });

  /// Creates or signs in to an account using the platform's Google identity
  /// flow. A successful result with `null` means the user cancelled sign-in.
  Future<Result<Session?>> signInWithGoogle({String? idToken});

  /// Exchanges a refresh token for a new pair. Returns `null` when the refresh
  /// token itself is no longer valid, which means the user must sign in again.
  Future<Session?> refresh(String refreshToken);

  Future<void> signOut();
}
