import 'dart:typed_data';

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

  /// Every event for these filters as a PDF. ADMIN and SUPERVISOR only.
  Future<Result<Uint8List>> exportReport({
    String? businessId,
    DateTime? from,
    DateTime? to,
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

  @override
  Future<Result<Uint8List>> exportReport({
    String? businessId,
    DateTime? from,
    DateTime? to,
  }) => guardApiCall(() async {
    final bytes = await _api.getReport(
      businessId: businessId,
      from: from == null ? null : isoDate(from),
      to: to == null ? null : isoDate(to),
    );
    // A copy, so the buffer holds the file and nothing else: on the web,
    // share_plus sends the whole buffer
    return Uint8List.fromList(bytes);
  });
}

/// `yyyy-MM-dd`, as Spring reads a `LocalDate` query parameter.
String isoDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-'
      '${two(date.day)}';
}
