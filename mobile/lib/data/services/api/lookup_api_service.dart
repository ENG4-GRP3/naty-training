import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/lookup_dtos.dart';

part 'lookup_api_service.g.dart';

/// Reads the companies (`BusinessController`), queues
/// (`DepartmentController`) and people (`UserController`) that tasks point at.
/// Writing to them is each feature's own API service.
@RestApi()
abstract class LookupApiService {
  factory LookupApiService(Dio dio, {String? baseUrl}) = _LookupApiService;

  @GET('/business')
  Future<List<BusinessDto>> getBusinesses();

  @GET('/department')
  Future<List<DepartmentDto>> getDepartments();

  @GET('/person')
  Future<List<PersonDto>> getPeople();
}
