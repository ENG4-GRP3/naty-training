import 'package:freezed_annotation/freezed_annotation.dart';

import 'user_role.dart';

part 'profile.freezed.dart';

/// The signed-in user's own profile.
@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required String id,

    /// What the user signs in with; it does not change with [name].
    required String username,
    required String name,
    String? email,
    String? phone,
    @Default(true) bool active,
    UserRole? role,
  }) = _Profile;

  const Profile._();

  /// "Natália" for "Natália Hang", for greetings.
  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return username;
    return trimmed.split(RegExp(r'\s+')).first;
  }
}
