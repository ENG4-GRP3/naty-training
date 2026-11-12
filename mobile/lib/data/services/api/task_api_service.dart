import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/task_dto.dart';
import 'model/task_request_dto.dart';

part 'task_api_service.g.dart';

/// Typed client for the backend `TaskController`.
@RestApi()
abstract class TaskApiService {
  factory TaskApiService(Dio dio, {String? baseUrl}) = _TaskApiService;

  @GET('/task')
  Future<List<TaskDto>> getTasks();

  @POST('/task')
  Future<TaskDto> createTask(@Body() TaskRequestDto request);

  @PUT('/task/{id}')
  Future<TaskDto> updateTask(
    @Path('id') String id,
    @Body() TaskRequestDto request,
  );

  @DELETE('/task/{id}')
  Future<void> deleteTask(@Path('id') String id);
}
