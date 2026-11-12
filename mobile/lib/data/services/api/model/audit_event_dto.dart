import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/audit_event.dart';
import 'flexible_date_time_converter.dart';
import 'task_wire_format.dart';

part 'audit_event_dto.freezed.dart';
part 'audit_event_dto.g.dart';

/// Mirrors `com.naty.training.dto.AuditEventResponse`, one entry of
/// `GET /history`.
@freezed
abstract class AuditEventDto with _$AuditEventDto {
  const factory AuditEventDto({
    String? id,
    required int rev,
    @FlexibleDateTimeConverter() required DateTime at,
    String? actor,
    String? taskId,
    String? taskName,
    String? businessId,
    String? business,
    String? department,
    String? status,
    String? action,
    String? description,
    int? score,
  }) = _AuditEventDto;

  const AuditEventDto._();

  factory AuditEventDto.fromJson(Map<String, dynamic> json) =>
      _$AuditEventDtoFromJson(json);

  static const _actions = {
    'CREATED': AuditAction.created,
    'MOVED': AuditAction.moved,
    'SCHEDULED': AuditAction.scheduled,
    'STEP_COMPLETED': AuditAction.stepCompleted,
    'STEP_REOPENED': AuditAction.stepReopened,
    'CANCELLED': AuditAction.cancelled,
    'RESTORED': AuditAction.restored,
    'UPDATED': AuditAction.updated,
    'DELETED': AuditAction.deleted,
    'ASSIGNED': AuditAction.assigned,
    'QUIZ_PASSED': AuditAction.quizPassed,
    'QUIZ_FAILED': AuditAction.quizFailed,
  };

  AuditEvent toDomain() => AuditEvent(
    // Older servers have no id; the revision is unique per task event there
    id: id ?? 'rev:$rev:${taskId ?? ''}',
    rev: rev,
    at: at,
    actor: actor ?? 'system',
    taskId: taskId,
    taskName: taskName ?? 'Tarefa',
    businessName: business ?? '',
    status: status == null ? null : TaskWireFormat.decodeStatus(status!),
    action: _actions[action?.toUpperCase()] ?? AuditAction.unknown,
    description: description ?? '',
    score: score,
  );
}
