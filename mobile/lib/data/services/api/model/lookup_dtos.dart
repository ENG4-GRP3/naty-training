import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/lookups.dart';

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
