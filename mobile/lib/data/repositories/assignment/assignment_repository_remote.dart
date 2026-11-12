import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../utils/result.dart';
import '../../network/api_error_mapper.dart';
import '../../services/api/assignment_api_service.dart';
import '../../services/api/model/quiz_dtos.dart';
import 'assignment_repository.dart';

/// [AssignmentRepository] backed by `MyAssignmentController`.
class AssignmentRepositoryRemote implements AssignmentRepository {
  AssignmentRepositoryRemote({required AssignmentApiService api}) : _api = api;

  final AssignmentApiService _api;

  @override
  Future<Result<List<MyAssignment>>> getMine() => guardApiCall(() async {
    final mine = await _api.getMine();
    return [for (final assignment in mine) assignment.toDomain()];
  });

  @override
  Future<Result<Quiz>> getQuiz(String assignmentId) =>
      guardApiCall(() async => (await _api.getQuiz(assignmentId)).toDomain());

  @override
  Future<Result<QuizResult>> submit(
    String assignmentId,
    Map<String, String> answers,
  ) => guardApiCall(() async {
    final result = await _api.submit(
      assignmentId,
      QuizAttemptRequestDto.fromAnswers(answers),
    );
    return result.toDomain();
  });
}
