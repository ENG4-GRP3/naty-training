import 'package:freezed_annotation/freezed_annotation.dart';

part 'account_credentials_dto.freezed.dart';
part 'account_credentials_dto.g.dart';

/// Request body for `POST /auth/signin`.
@freezed
abstract class AccountCredentialsDto with _$AccountCredentialsDto {
  const factory AccountCredentialsDto({
    required String username,
    required String password,
  }) = _AccountCredentialsDto;

  factory AccountCredentialsDto.fromJson(Map<String, dynamic> json) =>
      _$AccountCredentialsDtoFromJson(json);
}
