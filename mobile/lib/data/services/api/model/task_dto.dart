import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/assignment.dart';
import '../../../../domain/models/task.dart';
import 'assignment_dtos.dart';
import 'nullable_flexible_date_time_converter.dart';
import 'task_wire_format.dart';

part 'task_dto.freezed.dart';
part 'task_dto.g.dart';

/// Mirrors `com.naty.training.dto.TaskResponse`.
@freezed
abstract class TaskDto with _$TaskDto {
  const factory TaskDto({
    required String id,
    required String name,
    required String status,
    String? responsible,
    String? businessId,
    String? business,
    String? step,
    String? department,
    @NullableFlexibleDateTimeConverter() DateTime? createdAt,
    @NullableFlexibleDateTimeConverter() DateTime? completeAt,
    TaskAssigneeDto? assignee,
    @Default(0) int quizQuestionCount,
    TaskProgressDto? progress,
  }) = _TaskDto;

  const TaskDto._();

  factory TaskDto.fromJson(Map<String, dynamic> json) =>
      _$TaskDtoFromJson(json);

  Task toDomain() => Task(
    id: id,
    name: name,
    status: TaskWireFormat.decodeStatus(status),
    businessId: businessId,
    businessName: business ?? '',
    responsible: responsible ?? '',
    queues: TaskWireFormat.decodeQueues(department),
    steps: TaskWireFormat.decodeSteps(step),
    createdAt: createdAt,
    completeAt: completeAt,
    assignee: assignee?.toDomain(),
    quizQuestionCount: quizQuestionCount,
    progress: progress?.toDomain() ?? const TaskProgress(),
  );
}
