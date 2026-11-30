import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/audit_event_dto.dart';

part 'history_api_service.g.dart';

/// Typed client for `AuditController`: the deployment timeline, newest first,
/// already scoped to what the caller may see.
@RestApi()
abstract class HistoryApiService {
  factory HistoryApiService(Dio dio, {String? baseUrl}) = _HistoryApiService;

  /// [from] and [to] are `yyyy-MM-dd`, both inclusive; [page] starts at 1.
  @GET('/history')
  Future<List<AuditEventDto>> getHistory({
    @Query('businessId') String? businessId,
    @Query('from') String? from,
    @Query('to') String? to,
    @Query('page') int? page,
    @Query('size') int? size,
  });

  /// The whole timeline for these filters as a PDF. ADMIN and SUPERVISOR only.
  @GET('/history/report')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> getReport({
    @Query('businessId') String? businessId,
    @Query('from') String? from,
    @Query('to') String? to,
  });
}
