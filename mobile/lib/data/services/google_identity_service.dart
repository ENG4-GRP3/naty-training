import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract interface class GoogleIdentityService {
  bool get isConfigured;

  Future<void> initialize();

  Stream<String> get webIdTokens;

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

  @override
  bool get isConfigured => _serverClientId.isNotEmpty;

  Future<void> _ensureInitialized() {
    if (!isConfigured) {
      throw StateError('Google Sign-In is not configured.');
    }

    return _initialization ??= _googleSignIn.initialize(
      clientId: kIsWeb ? _serverClientId : _iosClientId,
      serverClientId: kIsWeb ? null : _serverClientId,
    );
  }

  @override
  Future<void> initialize() => _ensureInitialized();

  @override
  Stream<String> get webIdTokens async* {
    await _ensureInitialized();
    await for (final event in _googleSignIn.authenticationEvents) {
      if (event is GoogleSignInAuthenticationEventSignIn) {
        yield _requireIdToken(event.user.authentication.idToken);
      }
    }
  }

  @override
  Future<String?> authenticate() async {
    await _ensureInitialized();

    try {
      final account = await _googleSignIn.authenticate();
      return _requireIdToken(account.authentication.idToken);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  static String _requireIdToken(String? idToken) {
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google Sign-In did not return an ID token.');
    }
    return idToken;
  }
}
