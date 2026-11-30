import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/user_role.dart';

void main() {
  group('fromAuthority', () {
    test('reads the authorities the backend actually seeds', () {
      expect(UserRole.fromAuthority('ADMIN'), UserRole.admin);
      expect(UserRole.fromAuthority('SUPERVISOR'), UserRole.supervisor);
      expect(UserRole.fromAuthority('COMMMON_USER'), UserRole.user);
    });

    test('tolerates the ROLE_ prefix, casing and the fixed spelling', () {
      expect(UserRole.fromAuthority('role_admin'), UserRole.admin);
      expect(UserRole.fromAuthority(' ADMIN '), UserRole.admin);
      expect(UserRole.fromAuthority('COMMON_USER'), UserRole.user);
    });

    test('returns null for anything unrecognised', () {
      expect(UserRole.fromAuthority('ROOT'), isNull);
      expect(UserRole.fromAuthority(''), isNull);
    });
  });

  test('parseAll drops unknown authorities', () {
    expect(UserRole.parseAll(['ADMIN', 'ROOT', 'SUPERVISOR']), {
      UserRole.admin,
      UserRole.supervisor,
    });
  });

  test('only a USER is not privileged', () {
    expect(UserRole.admin.isPrivileged, isTrue);
    expect(UserRole.supervisor.isPrivileged, isTrue);
    expect(UserRole.user.isPrivileged, isFalse);
  });

  group('canManage encodes the RBAC hierarchy', () {
    test('admin outranks supervisor and user', () {
      expect(UserRole.admin.canManage(UserRole.supervisor), isTrue);
      expect(UserRole.admin.canManage(UserRole.user), isTrue);
    });

    test('supervisor outranks only user', () {
      expect(UserRole.supervisor.canManage(UserRole.user), isTrue);
      expect(UserRole.supervisor.canManage(UserRole.admin), isFalse);
    });

    test('no role manages itself', () {
      for (final role in UserRole.values) {
        expect(role.canManage(role), isFalse, reason: '$role');
      }
    });
  });
}
