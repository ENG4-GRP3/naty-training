// freezed copies @JsonKey from the factory onto the generated class, which is
// where json_serializable reads it; the analyzer can't see that
// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/person.dart';

part 'person_request_dto.freezed.dart';
part 'person_request_dto.g.dart';

/// Body of `POST /person` and `PUT /person/{id}`.
///
/// The server changes only what is sent, so an empty password, a missing
/// role and missing queues all leave the current ones alone.
@freezed
abstract class PersonRequestDto with _$PersonRequestDto {
  const factory PersonRequestDto({
    required String name,
    required String email,
    required String phone,

    /// `ativo` or `inativo`.
    required String active,
    @JsonKey(includeIfNull: false) String? password,
    @JsonKey(includeIfNull: false) String? role,
    @JsonKey(includeIfNull: false) List<String>? departmentIds,
  }) = _PersonRequestDto;

  factory PersonRequestDto.fromJson(Map<String, dynamic> json) =>
      _$PersonRequestDtoFromJson(json);

  factory PersonRequestDto.fromDraft(PersonDraft draft) => PersonRequestDto(
    name: draft.name.trim(),
    email: draft.email.trim().toLowerCase(),
    phone: draft.phone,
    active: draft.active ? 'ativo' : 'inativo',
    password: draft.password.isEmpty ? null : draft.password,
    role: draft.role?.authority,
    departmentIds: draft.queueIds,
  );
}
