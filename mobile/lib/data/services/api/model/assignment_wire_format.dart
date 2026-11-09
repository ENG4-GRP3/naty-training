import '../../../../domain/models/assignment.dart';

/// How the backend spells assignment types and statuses
/// (`AssignmentService.TYPE_*`, `TaskAssignment.PENDING`…).
abstract final class AssignmentWireFormat {
  static const _types = {
    AssigneeType.user: 'USER',
    AssigneeType.queue: 'QUEUE',
  };

  static String encodeType(AssigneeType type) => _types[type]!;

  /// Null for a type this app does not know.
  static AssigneeType? decodeType(String? raw) {
    final normalised = raw?.trim().toUpperCase();
    for (final MapEntry(:key, :value) in _types.entries) {
      if (value == normalised) return key;
    }
    return null;
  }

  static const _statuses = {
    AssignmentStatus.pending: 'pendente',
    AssignmentStatus.inProgress: 'em andamento',
    AssignmentStatus.completed: 'concluido',
  };

  /// Unknown values read as [AssignmentStatus.pending].
  static AssignmentStatus decodeStatus(String? raw) {
    final normalised = raw?.trim().toLowerCase();
    for (final MapEntry(:key, :value) in _statuses.entries) {
      if (value == normalised) return key;
    }
    return AssignmentStatus.pending;
  }
}
