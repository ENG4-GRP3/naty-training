import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/services/session_store.dart';
import 'package:training/domain/models/session.dart';
import 'package:training/domain/models/user_role.dart';

void main() {
  final session = Session(
    username: 'naty',
    accessToken: 'access',
    refreshToken: 'refresh',
    expiresAt: DateTime.utc(2099, 1, 1),
    roles: const {UserRole.supervisor, UserRole.admin},
  );

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<SecureSessionStore> nextLaunch() async {
    final store = SecureSessionStore();
    await store.restore();
    addTearDown(store.dispose);
    return store;
  }

  test('a saved session, roles included, survives a restart', () async {
    await (await nextLaunch()).save(session);

    final restored = await nextLaunch();

    expect(restored.session, session);
  });

  test('signing out forgets the session for the next launch too', () async {
    final store = await nextLaunch();
    await store.save(session);
    await store.clear();

    expect((await nextLaunch()).session, isNull);
  });

  test('an unreadable entry is dropped instead of crashing startup', () async {
    FlutterSecureStorage.setMockInitialValues({'session': 'not json'});

    final store = await nextLaunch();

    expect(store.session, isNull);
    expect(await const FlutterSecureStorage().read(key: 'session'), isNull);
  });

  test('changes are reported to listeners', () async {
    final store = await nextLaunch();
    final events = <Session?>[];
    final subscription = store.changes.listen(events.add);
    addTearDown(subscription.cancel);

    await store.save(session);
    await store.clear();
    await pumpEventQueue();

    expect(events, [session, null]);
  });
}
