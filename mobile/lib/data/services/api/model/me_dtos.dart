import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/profile.dart';
import '../../../../domain/models/user_role.dart';

part 'me_dtos.freezed.dart';
part 'me_dtos.g.dart';

/// Mirrors `com.naty.training.dto.MeResponse`.
@freezed
abstract class MeDto with _$MeDto {
  const factory MeDto({
    required String id,
    required String username,
    required String name,
    String? email,
    String? phone,
    String? active,
    String? role,
  }) = _MeDto;

  const MeDto._();

  factory MeDto.fromJson(Map<String, dynamic> json) => _$MeDtoFromJson(json);

  Profile toDomain() => Profile(
    id: id,
    username: username,
    name: name,
    email: email,
    phone: phone,
    // The column only holds "ativo" or "inativo"
    active: active != 'inativo',
    role: role == null ? null : UserRole.fromAuthority(role!),
  );
}

/// Body of `PUT /user/me`. An empty email or phone clears it.
@freezed
abstract class UpdateMeDto with _$UpdateMeDto {
  const factory UpdateMeDto({
    required String name,
    required String email,
    required String phone,
  }) = _UpdateMeDto;

  factory UpdateMeDto.fromJson(Map<String, dynamic> json) =>
      _$UpdateMeDtoFromJson(json);
}

/// Body of `PUT /user/me/password`.
@freezed
abstract class ChangePasswordDto with _$ChangePasswordDto {
  const factory ChangePasswordDto({
    required String currentPassword,
    required String newPassword,
  }) = _ChangePasswordDto;

  factory ChangePasswordDto.fromJson(Map<String, dynamic> json) =>
      _$ChangePasswordDtoFromJson(json);
}
