import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/session.dart';
import 'package:training/domain/models/user_role.dart';

Session sessionExpiringIn(Duration duration, {Set<UserRole> roles = const {}}) {
  return Session(
    username: 'naty',
    accessToken: 'access',
    refreshToken: 'refresh',
    expiresAt: DateTime.now().add(duration),
    roles: roles,
  );
}

void main() {
  test('effectiveRole is the highest role held', () {
    final session = sessionExpiringIn(
      const Duration(hours: 1),
      roles: {UserRole.user, UserRole.admin},
    );

    expect(session.effectiveRole, UserRole.admin);
  });

  test('effectiveRole falls back to the least privileged role', () {
    expect(
      sessionExpiringIn(const Duration(hours: 1)).effectiveRole,
      UserRole.user,
    );
  });

  test('isExpired tracks the expiry instant', () {
    expect(sessionExpiringIn(const Duration(hours: 1)).isExpired, isFalse);
    expect(sessionExpiringIn(const Duration(seconds: -1)).isExpired, isTrue);
  });

  test('needsRefresh fires a minute ahead of expiry', () {
    expect(sessionExpiringIn(const Duration(minutes: 5)).needsRefresh, isFalse);
    expect(sessionExpiringIn(const Duration(seconds: 30)).needsRefresh, isTrue);
  });
}
