// freezed copies @JsonKey from the factory onto the generated class, which is
// where json_serializable reads it; the analyzer can't see that
// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/business_model.dart';
import '../../../../utils/masks.dart';
import 'lenient_date_time_converter.dart';

part 'business_dtos.freezed.dart';
part 'business_dtos.g.dart';

/// Mirrors `com.naty.training.models.Business`, which `BusinessController`
/// returns as it is (no response DTO).
///
/// The entity's lazy `tasks` list is not declared here, so it is ignored.
/// `BusinessDto` in `lookup_dtos.dart` is the two-field view the task form
/// uses to pick a company; this is the whole record.
@freezed
abstract class BusinessDetailDto with _$BusinessDetailDto {
  const factory BusinessDetailDto({
    required String id,
    required String name,
    String? cnpj,
    String? phone,
    String? email,
    String? cep,
    String? address,
    String? situation,
    @LenientDateTimeConverter() DateTime? createdAt,
  }) = _BusinessDetailDto;

  const BusinessDetailDto._();

  factory BusinessDetailDto.fromJson(Map<String, dynamic> json) =>
      _$BusinessDetailDtoFromJson(json);

  BusinessModel toDomain() => BusinessModel(
    id: id,
    name: name,
    cnpj: digitsOf(cnpj),
    phone: _digitsOrNull(phone),
    email: _textOrNull(email),
    cep: _digitsOrNull(cep),
    address: _textOrNull(address),
    situation: BusinessSituation.fromWire(situation),
    createdAt: createdAt,
  );

  static String? _digitsOrNull(String? value) {
    final digits = digitsOf(value);
    return digits.isEmpty ? null : digits;
  }

  static String? _textOrNull(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }
}

/// Body of `POST /business` and `PUT /business/{id}`: the fields of
/// `Business` the web form sends, under the entity's own names.
///
/// `PUT` only changes what it receives (a missing or `null` field is left
/// alone), and `situation` is `NOT NULL` with a CHECK, so it always goes.
@freezed
abstract class BusinessRequestDto with _$BusinessRequestDto {
  const factory BusinessRequestDto({
    required String name,

    /// Digits only: the column is `varchar(14)`.
    required String cnpj,

    /// `ativo`, `pendente` or `desativado`.
    required String situation,
    @JsonKey(includeIfNull: false) String? phone,
    @JsonKey(includeIfNull: false) String? email,
    @JsonKey(includeIfNull: false) String? cep,
    @JsonKey(includeIfNull: false) String? address,
  }) = _BusinessRequestDto;

  factory BusinessRequestDto.fromJson(Map<String, dynamic> json) =>
      _$BusinessRequestDtoFromJson(json);

  /// [creating] decides what a blank optional field means: absent on a new
  /// company, and an empty string on an edit, which is how `PUT` is told to
  /// clear it.
  factory BusinessRequestDto.fromDraft(
    BusinessDraft draft, {
    required bool creating,
  }) {
    String? absentWhenBlank(String value) {
      final text = value.trim();
      return text.isEmpty ? null : text;
    }

    String? clearable(String value) =>
        creating ? absentWhenBlank(value) : value.trim();

    return BusinessRequestDto(
      name: draft.name.trim(),
      cnpj: draft.cnpj,
      situation: draft.situation.wire,
      phone: clearable(draft.phone),
      email: clearable(draft.email),
      address: clearable(draft.address),
      // CEP is UNIQUE: a blank one must be NULL, because "" would collide
      // with the next company that has none
      cep: absentWhenBlank(draft.cep),
    );
  }
}
