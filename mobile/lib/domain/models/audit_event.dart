import 'package:freezed_annotation/freezed_annotation.dart';

import 'task.dart';

part 'audit_event.freezed.dart';

/// What happened, as the backend's `AuditEventResponse.AuditAction` says.
enum AuditAction {
  created,
  moved,
  scheduled,
  stepCompleted,
  stepReopened,
  cancelled,
  restored,
  updated,
  deleted,
  assigned,
  quizPassed,
  quizFailed,

  /// An action this app does not know yet; shown like [updated].
  unknown,
}

/// One entry of the deployment timeline: who did what to which task, when.
@freezed
abstract class AuditEvent with _$AuditEvent {
  const factory AuditEvent({
    /// Unique per event; a quiz attempt and the move it causes share [rev].
    required String id,
    required int rev,
    required DateTime at,
    required String actor,
    String? taskId,
    @Default('') String taskName,
    @Default('') String businessName,

    /// The task's status at that moment.
    TaskStatus? status,
    required AuditAction action,

    /// Follows [actor]: "Maria respondeu o questionário…".
    @Default('') String description,

    /// The attempt's percentage, for quiz events.
    int? score,
  }) = _AuditEvent;

  const AuditEvent._();

  bool get isQuiz =>
      action == AuditAction.quizPassed || action == AuditAction.quizFailed;
}
