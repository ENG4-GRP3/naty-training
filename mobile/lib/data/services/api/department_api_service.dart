import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/department_request_dto.dart';
import 'model/lookup_dtos.dart';

part 'department_api_service.g.dart';

/// Typed client for `DepartmentController` (`/department`): the queues.
/// Anyone signed in reads them; every write needs an admin.
@RestApi()
abstract class DepartmentApiService {
  factory DepartmentApiService(Dio dio, {String? baseUrl}) =
      _DepartmentApiService;

  @GET('/department')
  Future<List<DepartmentDto>> getDepartments();

  /// A 409 when another queue has the name, whatever its case.
  @POST('/department')
  Future<DepartmentDto> createDepartment(@Body() DepartmentRequestDto request);

  /// Also renames the queue in the tags of every task.
  @PUT('/department/{id}')
  Future<DepartmentDto> updateDepartment(
    @Path('id') String id,
    @Body() DepartmentRequestDto request,
  );

  /// A 409 while tasks are assigned to the queue. Its members leave it.
  @DELETE('/department/{id}')
  Future<void> deleteDepartment(@Path('id') String id);
}
