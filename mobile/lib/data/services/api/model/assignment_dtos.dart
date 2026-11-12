import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/assignment.dart';
import 'assignment_wire_format.dart';
import 'nullable_flexible_date_time_converter.dart';
import 'task_wire_format.dart';

part 'assignment_dtos.freezed.dart';
part 'assignment_dtos.g.dart';

/// `TaskResponse.Assignee`: who a task is assigned to.
@freezed
abstract class TaskAssigneeDto with _$TaskAssigneeDto {
  const factory TaskAssigneeDto({
    required String type,
    required String id,
    String? name,
  }) = _TaskAssigneeDto;

  const TaskAssigneeDto._();

  factory TaskAssigneeDto.fromJson(Map<String, dynamic> json) =>
      _$TaskAssigneeDtoFromJson(json);

  /// Null for a type this app does not know.
  TaskAssignee? toDomain() {
    final kind = AssignmentWireFormat.decodeType(type);
    if (kind == null) return null;
    return TaskAssignee(type: kind, id: id, name: name ?? '');
  }
}

/// `TaskResponse.Progress`.
@freezed
abstract class TaskProgressDto with _$TaskProgressDto {
  const factory TaskProgressDto({
    @Default(0) int assigned,
    @Default(0) int completed,
    @Default(0) int inProgress,
  }) = _TaskProgressDto;

  const TaskProgressDto._();

  factory TaskProgressDto.fromJson(Map<String, dynamic> json) =>
      _$TaskProgressDtoFromJson(json);

  TaskProgress toDomain() => TaskProgress(
    assigned: assigned,
    completed: completed,
    inProgress: inProgress,
  );
}

/// Body of `PUT /task/{id}/assignment`, and the `assignee` of `POST /task`
/// (`com.naty.training.dto.AssigneeRequest`). A null [type] unassigns.
@freezed
abstract class AssigneeRequestDto with _$AssigneeRequestDto {
  const factory AssigneeRequestDto({
    String? type,
    String? personId,
    String? departmentId,
  }) = _AssigneeRequestDto;

  factory AssigneeRequestDto.fromJson(Map<String, dynamic> json) =>
      _$AssigneeRequestDtoFromJson(json);

  factory AssigneeRequestDto.fromDomain(TaskAssignee? assignee) =>
      switch (assignee) {
        null => const AssigneeRequestDto(),
        TaskAssignee(type: AssigneeType.user, :final id) => AssigneeRequestDto(
          type: AssignmentWireFormat.encodeType(AssigneeType.user),
          personId: id,
        ),
        TaskAssignee(type: AssigneeType.queue, :final id) => AssigneeRequestDto(
          type: AssignmentWireFormat.encodeType(AssigneeType.queue),
          departmentId: id,
        ),
      };
}

/// Mirrors `com.naty.training.dto.AssigneeProgressResponse`.
@freezed
abstract class AssigneeProgressDto with _$AssigneeProgressDto {
  const factory AssigneeProgressDto({
    required String assignmentId,
    required String personId,
    String? personName,
    String? via,
    String? department,
    required String status,
    @Default(0) int attempts,
    int? bestScore,
    @NullableFlexibleDateTimeConverter() DateTime? lastAttemptAt,
    @NullableFlexibleDateTimeConverter() DateTime? completedAt,
  }) = _AssigneeProgressDto;

  const AssigneeProgressDto._();

  factory AssigneeProgressDto.fromJson(Map<String, dynamic> json) =>
      _$AssigneeProgressDtoFromJson(json);

  AssigneeProgress toDomain() => AssigneeProgress(
    assignmentId: assignmentId,
    personId: personId,
    personName: personName ?? '',
    queueName: AssignmentWireFormat.decodeType(via) == AssigneeType.queue
        ? department
        : null,
    status: AssignmentWireFormat.decodeStatus(status),
    attempts: attempts,
    bestScore: bestScore,
    lastAttemptAt: lastAttemptAt,
    completedAt: completedAt,
  );
}

/// Mirrors `com.naty.training.dto.MyAssignmentResponse`.
@freezed
abstract class MyAssignmentDto with _$MyAssignmentDto {
  const factory MyAssignmentDto({
    required String id,
    required String taskId,
    required String taskName,
    String? businessId,
    String? business,
    required String taskStatus,
    required String status,
    @Default(0) int attempts,
    int? bestScore,
    @Default(0) int questionCount,
    @NullableFlexibleDateTimeConverter() DateTime? assignedAt,
    @NullableFlexibleDateTimeConverter() DateTime? completedAt,
  }) = _MyAssignmentDto;

  const MyAssignmentDto._();

  factory MyAssignmentDto.fromJson(Map<String, dynamic> json) =>
      _$MyAssignmentDtoFromJson(json);

  MyAssignment toDomain() => MyAssignment(
    id: id,
    taskId: taskId,
    taskName: taskName,
    businessName: business ?? '',
    taskStatus: TaskWireFormat.decodeStatus(taskStatus),
    status: AssignmentWireFormat.decodeStatus(status),
    attempts: attempts,
    bestScore: bestScore,
    questionCount: questionCount,
    assignedAt: assignedAt,
    completedAt: completedAt,
  );
}
