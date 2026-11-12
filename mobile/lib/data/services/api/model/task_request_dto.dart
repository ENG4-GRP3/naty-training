import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/task.dart';
import 'local_date_time_converter.dart';
import 'task_wire_format.dart';

part 'task_request_dto.freezed.dart';
part 'task_request_dto.g.dart';

/// Body of `POST /task` and `PUT /task/{id}`
/// (`com.naty.training.dto.TaskRequest`).
///
/// `PUT` replaces every field, so it always carries the whole task.
@freezed
abstract class TaskRequestDto with _$TaskRequestDto {
  const factory TaskRequestDto({
    required String name,
    required String responsible,
    required String? businessId,
    required String step,
    required String department,
    required String status,
    @LocalDateTimeConverter() DateTime? completeAt,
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

  factory TaskRequestDto.fromDraft(TaskDraft draft) => TaskRequestDto(
    name: draft.name,
    responsible: draft.responsible,
    businessId: draft.businessId,
    step: TaskWireFormat.encodeSteps(draft.steps),
    department: TaskWireFormat.encodeQueues(draft.queues),
    status: TaskWireFormat.encodeStatus(draft.statusFor()),
    completeAt: draft.scheduledFor,
  );
}
