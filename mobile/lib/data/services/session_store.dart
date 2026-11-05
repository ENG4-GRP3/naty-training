import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/models/session.dart';
import '../../domain/models/user_role.dart';

/// Holds the active [Session] and notifies listeners when it changes.
///
/// The app uses [SecureSessionStore], so a sign-in survives a restart;
/// [InMemorySessionStore] is for tests.
abstract interface class SessionStore {
  Session? get session;

  /// Emits on every sign-in, refresh and sign-out.
  Stream<Session?> get changes;

  Future<void> save(Session session);

  Future<void> clear();

  Future<void> dispose();
}

class InMemorySessionStore implements SessionStore {
  final _controller = StreamController<Session?>.broadcast();
  Session? _session;

  @override
  Session? get session => _session;

  @override
  Stream<Session?> get changes => _controller.stream;

  @override
  Future<void> save(Session session) async {
    _session = session;
    _controller.add(session);
  }

  @override
  Future<void> clear() async {
    _session = null;
    _controller.add(null);
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

/// Keeps the session in the platform keystore (Keychain / Android Keystore)
/// so the user stays signed in across launches.
///
/// Call [restore] once before anything reads [session]. A restored access
/// token may already be expired; `AuthInterceptor` renews it on the first 401.
class SecureSessionStore implements SessionStore {
  SecureSessionStore({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) : _storage = storage;

  static const _key = 'session';

  final FlutterSecureStorage _storage;
  final _controller = StreamController<Session?>.broadcast();
  Session? _session;

  @override
  Session? get session => _session;

  @override
  Stream<Session?> get changes => _controller.stream;

  /// Loads the session saved by a previous launch, if any. An entry that can
  /// no longer be read (keystore reset, older format) is discarded, which
  /// simply means signing in again.
  Future<void> restore() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw != null) _session = _decode(raw);
    } on Object catch (error) {
      debugPrint('[session] discarding stored session: $error');
      await _deleteQuietly();
    }
  }

  @override
  Future<void> save(Session session) async {
    _session = session;
    // The in-memory session is what requests use, so a keystore failure only
    // costs persistence across restarts and must not fail the sign-in
    try {
      await _storage.write(key: _key, value: _encode(session));
    } on Object catch (error) {
      debugPrint('[session] could not persist the session: $error');
    }
    _controller.add(session);
  }

  @override
  Future<void> clear() async {
    _session = null;
    await _deleteQuietly();
    _controller.add(null);
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }

  Future<void> _deleteQuietly() async {
    try {
      await _storage.delete(key: _key);
    } on Object catch (error) {
      debugPrint('[session] could not delete the stored session: $error');
    }
  }

  static String _encode(Session session) => jsonEncode({
    'username': session.username,
    'accessToken': session.accessToken,
    'refreshToken': session.refreshToken,
    'expiresAt': session.expiresAt.toUtc().toIso8601String(),
    'roles': [for (final role in session.roles) role.authority],
  });

  static Session _decode(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return Session(
      username: json['username'] as String,
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      roles: UserRole.parseAll((json['roles'] as List).cast<String>()),
    );
  }
}
