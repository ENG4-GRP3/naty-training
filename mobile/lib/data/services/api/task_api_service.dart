import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/assignment_dtos.dart';
import 'model/quiz_dtos.dart';
import 'model/task_dto.dart';
import 'model/task_request_dto.dart';

part 'task_api_service.g.dart';

/// Typed client for the backend `TaskController` and `TaskQuizController`.
@RestApi()
abstract class TaskApiService {
  factory TaskApiService(Dio dio, {String? baseUrl}) = _TaskApiService;

  @GET('/task')
  Future<List<TaskDto>> getTasks();

  /// Also takes the new task's assignee and quiz (admins only).
  @POST('/task')
  Future<TaskDto> createTask(@Body() TaskRequestDto request);

  /// Replaces the task's own fields; its assignee and quiz are left alone.
  @PUT('/task/{id}')
  Future<TaskDto> updateTask(
    @Path('id') String id,
    @Body() TaskRequestDto request,
  );

  @DELETE('/task/{id}')
  Future<void> deleteTask(@Path('id') String id);

  /// The quiz with its answers marked. ADMIN and SUPERVISOR.
  @GET('/task/{id}/quiz')
  Future<TaskQuizDto> getQuiz(@Path('id') String id);

  /// Replaces the quiz; no questions removes it. ADMIN only, and a 409 once
  /// someone has answered it.
  @PUT('/task/{id}/quiz')
  Future<TaskQuizDto> saveQuiz(
    @Path('id') String id,
    @Body() QuizRequestDto request,
  );

  /// Assigns the task to a person or a queue, or unassigns it. ADMIN only.
  @PUT('/task/{id}/assignment')
  Future<TaskDto> assign(
    @Path('id') String id,
    @Body() AssigneeRequestDto request,
  );

  /// Each person the task reaches and how far they have got.
  @GET('/task/{id}/assignments')
  Future<List<AssigneeProgressDto>> getProgress(@Path('id') String id);
}
