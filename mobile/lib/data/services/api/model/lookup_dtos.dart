import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/lookups.dart';
import '../../../../domain/models/user_role.dart';

part 'lookup_dtos.freezed.dart';
part 'lookup_dtos.g.dart';

/// The fields of `com.naty.training.models.Business` the app uses; the rest
/// (CNPJ, address, …) is ignored.
@freezed
abstract class BusinessDto with _$BusinessDto {
  const factory BusinessDto({required String id, required String name}) =
      _BusinessDto;

  const BusinessDto._();

  factory BusinessDto.fromJson(Map<String, dynamic> json) =>
      _$BusinessDtoFromJson(json);

  Business toDomain() => Business(id: id, name: name);
}

/// Mirrors `com.naty.training.models.Department`.
@freezed
abstract class DepartmentDto with _$DepartmentDto {
  const factory DepartmentDto({
    required String id,
    required String name,
    String? situation,
  }) = _DepartmentDto;

  const DepartmentDto._();

  factory DepartmentDto.fromJson(Map<String, dynamic> json) =>
      _$DepartmentDtoFromJson(json);

  Department toDomain() => Department(id: id, name: name);
}

/// Mirrors `com.naty.training.models.User`: a person, as `/person` sends it,
/// with their account's `role` and the queues they belong to.
@freezed
abstract class PersonDto with _$PersonDto {
  const factory PersonDto({
    required String id,
    required String name,
    String? email,
    String? phone,
    String? active,
    String? role,
    @Default(<DepartmentDto>[]) List<DepartmentDto> departments,
  }) = _PersonDto;

  const PersonDto._();

  factory PersonDto.fromJson(Map<String, dynamic> json) =>
      _$PersonDtoFromJson(json);

  Person toDomain() => Person(
    id: id,
    name: name,
    email: email,
    phone: phone,
    active: active != 'inativo',
    role: role == null ? null : UserRole.fromAuthority(role!),
    queues: [for (final d in departments) d.toDomain()]
      ..sort((a, b) => a.name.compareTo(b.name)),
  );
}
