import 'package:freezed_annotation/freezed_annotation.dart';

import 'user_role.dart';

part 'session.freezed.dart';

/// An authenticated session: the JWT pair plus who it belongs to.
@freezed
abstract class Session with _$Session {
  const factory Session({
    required String username,
    required String accessToken,
    required String refreshToken,
    required DateTime expiresAt,
    @Default(<UserRole>{}) Set<UserRole> roles,
  }) = _Session;

  const Session._();

  /// Highest role held, which decides what the UI is allowed to show.
  UserRole get effectiveRole => roles.isEmpty
      ? UserRole.user
      : roles.reduce((a, b) => a.index >= b.index ? a : b);

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Refresh slightly ahead of expiry so in-flight requests do not race it.
  bool get needsRefresh =>
      DateTime.now().isAfter(expiresAt.subtract(const Duration(minutes: 1)));
}
