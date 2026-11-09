import '../../../domain/models/audit_event.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/history_api_service.dart';

/// The deployment timeline (`GET /history`), newest first. The server already
/// limits it to what the signed-in user may see.
abstract interface class HistoryRepository {
  /// One [page] (from 1) of up to [size] events, optionally only for
  /// [businessId] and between [from] and [to] (whole days, inclusive).
  Future<Result<List<AuditEvent>>> getHistory({
    String? businessId,
    DateTime? from,
    DateTime? to,
    int page = 1,
    int size = 30,
  });
}

class HistoryRepositoryRemote implements HistoryRepository {
  HistoryRepositoryRemote({required HistoryApiService api}) : _api = api;

  final HistoryApiService _api;

  @override
  Future<Result<List<AuditEvent>>> getHistory({
    String? businessId,
    DateTime? from,
    DateTime? to,
    int page = 1,
    int size = 30,
  }) => guardApiCall(() async {
    final events = await _api.getHistory(
      businessId: businessId,
      from: from == null ? null : isoDate(from),
      to: to == null ? null : isoDate(to),
      page: page,
      size: size,
    );
    return [for (final event in events) event.toDomain()];
  });
}

/// `yyyy-MM-dd`, as Spring reads a `LocalDate` query parameter.
String isoDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-'
      '${two(date.day)}';
}
