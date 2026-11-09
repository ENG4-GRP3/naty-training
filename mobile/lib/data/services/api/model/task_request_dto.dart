// freezed copies @JsonKey/@JsonSerializable from the factory onto the generated
// class, which is where json_serializable reads them; the analyzer can't see that
// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/task.dart';
import 'assignment_dtos.dart';
import 'local_date_time_converter.dart';
import 'quiz_dtos.dart';
import 'task_wire_format.dart';

part 'task_request_dto.freezed.dart';
part 'task_request_dto.g.dart';

/// Body of `POST /task` and `PUT /task/{id}`
/// (`com.naty.training.dto.TaskRequest`).
///
/// `PUT` replaces every field, so it always carries the whole task. Its
/// [assignee] and [quiz] are left out: the server reads them on `POST` only,
/// and changes them through their own endpoints.
@freezed
abstract class TaskRequestDto with _$TaskRequestDto {
  @JsonSerializable(explicitToJson: true)
  const factory TaskRequestDto({
    required String name,
    required String responsible,
    required String? businessId,
    required String step,
    required String department,
    required String status,
    @LocalDateTimeConverter() DateTime? completeAt,
    @JsonKey(includeIfNull: false) AssigneeRequestDto? assignee,
    @JsonKey(includeIfNull: false) QuizRequestDto? quiz,
  }) = _TaskRequestDto;

  factory TaskRequestDto.fromJson(Map<String, dynamic> json) =>
      _$TaskRequestDtoFromJson(json);

  factory TaskRequestDto.fromTask(Task task) => TaskRequestDto(
    name: task.name,
    responsible: task.responsible,
    businessId: task.businessId,
    step: TaskWireFormat.encodeSteps(task.steps),
    department: TaskWireFormat.encodeQueues(task.queues),
    status: TaskWireFormat.encodeStatus(task.status),
    completeAt: task.completeAt,
  );

  /// For `POST /task`: the new task, with its assignee and quiz if it has them.
  factory TaskRequestDto.fromDraft(TaskDraft draft) {
    final quiz = draft.quiz;
    return TaskRequestDto(
      name: draft.name,
      responsible: draft.responsible,
      businessId: draft.businessId,
      step: TaskWireFormat.encodeSteps(draft.steps),
      department: TaskWireFormat.encodeQueues(draft.queues),
      status: TaskWireFormat.encodeStatus(draft.statusFor()),
      completeAt: draft.scheduledFor,
      assignee: draft.assignee == null
          ? null
          : AssigneeRequestDto.fromDomain(draft.assignee),
      quiz: quiz == null || quiz.isEmpty
          ? null
          : QuizRequestDto.fromDraft(quiz),
    );
  }
}
