import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../utils/result.dart';

/// The signed-in user's assigned tasks and their quizzes.
abstract interface class AssignmentRepository {
  /// Tasks assigned to the signed-in user, directly or through a queue.
  Future<Result<List<MyAssignment>>> getMine();

  /// The quiz of [assignmentId], without its answers.
  Future<Result<Quiz>> getQuiz(String assignmentId);

  /// Sends one attempt; [answers] maps each question id to the chosen option
  /// id. The server grades it.
  Future<Result<QuizResult>> submit(
    String assignmentId,
    Map<String, String> answers,
  );
}
