import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/lookup_dtos.dart';

part 'lookup_api_service.g.dart';

/// Reads the companies (`BusinessController`) and queues
/// (`DepartmentController`) that tasks and users point at.
@RestApi()
abstract class LookupApiService {
  factory LookupApiService(Dio dio, {String? baseUrl}) = _LookupApiService;

  @GET('/business')
  Future<List<BusinessDto>> getBusinesses();

  @GET('/department')
  Future<List<DepartmentDto>> getDepartments();
}
