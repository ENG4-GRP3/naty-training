import 'package:freezed_annotation/freezed_annotation.dart';

part 'department_request_dto.freezed.dart';
part 'department_request_dto.g.dart';

/// Body of `POST /department` and `PUT /department/{id}`.
///
/// `situation` is left out: the server fills it in for a new queue and keeps
/// it on an edit.
@freezed
abstract class DepartmentRequestDto with _$DepartmentRequestDto {
  const factory DepartmentRequestDto({required String name}) =
      _DepartmentRequestDto;

  factory DepartmentRequestDto.fromJson(Map<String, dynamic> json) =>
      _$DepartmentRequestDtoFromJson(json);
}
