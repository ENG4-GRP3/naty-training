import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/repositories/auth/auth_repository_mock.dart';
import 'package:training/data/services/session_store.dart';
import 'package:training/domain/models/session.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/utils/result.dart';

void main() {
  late InMemorySessionStore store;
  late AuthRepositoryMock repository;

  setUp(() {
    store = InMemorySessionStore();
    repository = AuthRepositoryMock(
      sessionStore: store,
      latency: Duration.zero,
    );
  });
  tearDown(() => store.dispose());

  test('any username and password sign in', () async {
    final result = await repository.signIn(
      username: 'anyone',
      password: 'whatever',
    );

    expect(result, isA<Ok<Session>>());
    expect(repository.currentSession?.username, 'anyone');
    expect(repository.isAuthenticated, isTrue);
    expect(repository.currentSession!.isExpired, isFalse);
  });

  test('the username picks the role; anyone else is a USER', () async {
    for (final (username, role) in [
      ('admin', UserRole.admin),
      ('supervisor', UserRole.supervisor),
      ('anyone', UserRole.user),
    ]) {
      await repository.signIn(username: username, password: 'x');
      expect(repository.currentSession?.effectiveRole, role, reason: username);

      await repository.refresh('mock-refresh-token');
      expect(repository.currentSession?.effectiveRole, role, reason: username);
    }
  });

  test('sign-in and sign-out are announced on sessionChanges', () async {
    final changes = <String?>[];
    final subscription = repository.sessionChanges.listen(
      (session) => changes.add(session?.username),
    );
    addTearDown(subscription.cancel);

    await repository.signIn(username: 'naty', password: 'x');
    await repository.signOut();
    await pumpEventQueue();

    expect(changes, ['naty', null]);
    expect(repository.currentSession, isNull);
  });

  test('refresh renews the session for the same user', () async {
    await repository.signIn(username: 'naty', password: 'x');

    final renewed = await repository.refresh('mock-refresh-token');

    expect(renewed?.username, 'naty');
    expect(repository.currentSession, renewed);
  });

  test('refresh after sign-out fails, as an expired token would', () async {
    expect(await repository.refresh('mock-refresh-token'), isNull);
  });
}
