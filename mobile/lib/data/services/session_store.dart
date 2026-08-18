import 'dart:async';

import '../../domain/models/session.dart';

/// Holds the active [Session] and notifies listeners when it changes.
///
/// This scaffold keeps the session in memory only, so it is lost on restart.
/// Swap [InMemorySessionStore] for a `flutter_secure_storage`-backed
/// implementation to persist the refresh token across launches.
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
