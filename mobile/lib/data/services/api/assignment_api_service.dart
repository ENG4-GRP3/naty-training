import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'model/assignment_dtos.dart';
import 'model/quiz_dtos.dart';

part 'assignment_api_service.g.dart';

/// Typed client for `MyAssignmentController`: the signed-in user's own
/// assigned tasks and their quizzes.
@RestApi()
abstract class AssignmentApiService {
  factory AssignmentApiService(Dio dio, {String? baseUrl}) =
      _AssignmentApiService;

  @GET('/user/me/assignments')
  Future<List<MyAssignmentDto>> getMine();

  /// The quiz without its answers.
  @GET('/user/me/assignments/{id}/quiz')
  Future<AssignmentQuizDto> getQuiz(@Path('id') String id);

  /// Grades one attempt.
  @POST('/user/me/assignments/{id}/attempts')
  Future<QuizAttemptResultDto> submit(
    @Path('id') String id,
    @Body() QuizAttemptRequestDto request,
  );
}
