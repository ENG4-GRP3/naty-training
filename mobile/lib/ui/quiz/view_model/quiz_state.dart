import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../domain/models/quiz.dart';

part 'quiz_state.freezed.dart';

/// One run through a quiz: what has been picked so far, which question is on
/// screen, and how the last attempt went.
@freezed
abstract class QuizState with _$QuizState {
  const factory QuizState({
    required Quiz quiz,

    /// The chosen option id of each answered question, by question id.
    @Default(<String, String>{}) Map<String, String> answers,

    /// Index of the question on screen.
    @Default(0) int current,
    @Default(false) bool isSubmitting,

    /// Set once an attempt is graded, until the user tries again.
    QuizResult? result,
    String? errorMessage,

    /// The quiz's video is on screen instead of the questions. Each attempt
    /// starts on it when there is one; it can be skipped.
    @Default(false) bool showingVideo,
  }) = _QuizState;

  const QuizState._();

  int get questionCount => quiz.questions.length;

  QuizQuestion? get currentQuestion =>
      current < questionCount ? quiz.questions[current] : null;

  /// The option picked for the question on screen.
  String? get currentAnswer {
    final question = currentQuestion;
    return question == null ? null : answers[question.id];
  }

  bool get isFirst => current == 0;

  bool get isLast => current >= questionCount - 1;

  int get answeredCount =>
      quiz.questions.where((q) => answers.containsKey(q.id)).length;

  bool get allAnswered => questionCount > 0 && answeredCount == questionCount;

  bool get canSubmit => allAnswered && !isSubmitting && result == null;
}
