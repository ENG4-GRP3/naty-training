import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/session.dart';
import '../../../../domain/models/user_role.dart';
import 'flexible_date_time_converter.dart';

part 'token_dto.freezed.dart';
part 'token_dto.g.dart';

/// Mirrors `com.naty.training.models.Security.Token`.
@freezed
abstract class TokenDto with _$TokenDto {
  const factory TokenDto({
    required String username,
    @Default(false) bool authenticated,
    @FlexibleDateTimeConverter() required DateTime created,
    @FlexibleDateTimeConverter() required DateTime expiration,
    required String accessToken,
    required String refreshToken,
  }) = _TokenDto;

  const TokenDto._();

  factory TokenDto.fromJson(Map<String, dynamic> json) =>
      _$TokenDtoFromJson(json);

  /// Maps the transport object onto the domain [Session].
  ///
  /// The backend does not return authorities on this payload, so roles are
  /// decoded from the JWT claims by the repository instead.
  Session toDomain({Set<UserRole> roles = const <UserRole>{}}) => Session(
    username: username,
    accessToken: accessToken,
    refreshToken: refreshToken,
    expiresAt: expiration,
    roles: roles,
  );
}
