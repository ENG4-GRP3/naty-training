import 'package:google_sign_in/google_sign_in.dart';

abstract interface class GoogleIdentityService {
  /// Returns a Google ID token, or `null` when the user cancels the flow.
  Future<String?> authenticate();
}

class GoogleSignInIdentityService implements GoogleIdentityService {
  GoogleSignInIdentityService({
    required String serverClientId,
    String? iosClientId,
    GoogleSignIn? googleSignIn,
  }) : _serverClientId = serverClientId,
       _iosClientId = iosClientId,
       _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final String _serverClientId;
  final String? _iosClientId;
  final GoogleSignIn _googleSignIn;
  Future<void>? _initialization;

  Future<void> _ensureInitialized() => _initialization ??= _googleSignIn
      .initialize(clientId: _iosClientId, serverClientId: _serverClientId);

  @override
  Future<String?> authenticate() async {
    await _ensureInitialized();

    try {
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw StateError('Google Sign-In did not return an ID token.');
      }
      return idToken;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }
}
