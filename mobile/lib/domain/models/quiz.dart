import 'package:freezed_annotation/freezed_annotation.dart';

import '../../utils/youtube.dart';
import 'assignment.dart';
import 'task.dart';

part 'quiz.freezed.dart';

/// A score has to be strictly above this to pass: 7 of 10 fails, 3 of 4
/// passes. The server grades every attempt (`QuizService.PASS_PERCENT`); the
/// app uses this to explain the rule, and the mock repository to grade offline.
const int quizPassPercent = 70;

/// Whether [correct] answers out of [total] pass.
bool quizPasses(int correct, int total) =>
    total > 0 && correct * 100 > total * quizPassPercent;

/// The percentage of [correct] answers, rounded down as the server does.
int quizScore(int correct, int total) =>
    total == 0 ? 0 : correct * 100 ~/ total;

/// One choice of a [QuizQuestion]. Which one is correct is never sent to the
/// person answering.
@freezed
abstract class QuizOption with _$QuizOption {
  const factory QuizOption({required String id, required String text}) =
      _QuizOption;
}

@freezed
abstract class QuizQuestion with _$QuizQuestion {
  const factory QuizQuestion({
    required String id,
    required String statement,
    @Default(<QuizOption>[]) List<QuizOption> options,
  }) = _QuizQuestion;
}

/// The quiz of one of the signed-in user's assignments, ready to answer.
@freezed
abstract class Quiz with _$Quiz {
  const factory Quiz({
    required String assignmentId,
    required String taskId,
    required String taskName,
    required AssignmentStatus status,
    @Default(0) int attempts,
    int? bestScore,
    @Default(quizPassPercent) int passPercent,
    @Default(<QuizQuestion>[]) List<QuizQuestion> questions,

    /// A YouTube video to watch before answering, or null.
    String? videoUrl,
  }) = _Quiz;

  const Quiz._();

  /// Already passed: there is nothing left to answer.
  bool get isCompleted => status == AssignmentStatus.completed;

  /// The id of [videoUrl]'s video, or null when there is none (or it can't
  /// be read).
  String? get videoId => youtubeVideoId(videoUrl);

  bool get hasVideo => videoId != null;
}

/// How one attempt went, as the server graded it.
@freezed
abstract class QuizResult with _$QuizResult {
  const factory QuizResult({
    required int correct,
    required int total,
    required int score,
    required bool passed,
    @Default(quizPassPercent) int passPercent,

    /// Whether each question, by id, was answered correctly.
    @Default(<String, bool>{}) Map<String, bool> correctByQuestion,
    required AssignmentStatus assignmentStatus,
    required TaskStatus taskStatus,
  }) = _QuizResult;
}

/// One option as its author writes it.
@freezed
abstract class OptionDraft with _$OptionDraft {
  const factory OptionDraft({
    required String text,
    @Default(false) bool correct,
  }) = _OptionDraft;
}

@freezed
abstract class QuestionDraft with _$QuestionDraft {
  const factory QuestionDraft({
    required String statement,
    @Default(<OptionDraft>[]) List<OptionDraft> options,
  }) = _QuestionDraft;
}

/// A quiz as the task form writes it. No questions means no quiz.
@freezed
abstract class QuizDraft with _$QuizDraft {
  const factory QuizDraft({
    @Default(<QuestionDraft>[]) List<QuestionDraft> questions,

    /// A YouTube link shown before the questions. Null means no video; the
    /// form sends `''` when "Adicionar Vídeo" is ticked but the link is empty.
    String? videoUrl,
  }) = _QuizDraft;

  const QuizDraft._();

  static const int maxQuestions = 50;
  static const int maxOptions = 10;
  static const int maxStatement = 500;
  static const int maxOptionText = 300;

  bool get isEmpty => questions.isEmpty;

  /// What is wrong with this quiz, or null when it can be saved. The same
  /// rules and wording as the server's `QuizService.validate`, so the form
  /// catches them before a round trip. The video link is checked last, by
  /// the same rule as the server (`utils/youtube.dart`).
  String? get problem {
    if (questions.length > maxQuestions) {
      return 'O questionário pode ter no máximo $maxQuestions perguntas.';
    }
    for (var i = 0; i < questions.length; i++) {
      final number = i + 1;
      final question = questions[i];
      final statement = question.statement.trim();
      if (statement.isEmpty) return 'Escreva o enunciado da pergunta $number.';
      if (statement.length > maxStatement) {
        return 'O enunciado da pergunta $number passa de $maxStatement '
            'caracteres.';
      }
      if (question.options.length < 2) {
        return 'A pergunta $number precisa de pelo menos 2 alternativas.';
      }
      if (question.options.length > maxOptions) {
        return 'A pergunta $number pode ter no máximo $maxOptions '
            'alternativas.';
      }
      for (var j = 0; j < question.options.length; j++) {
        final text = question.options[j].text.trim();
        if (text.isEmpty) {
          return 'Preencha a alternativa ${j + 1} da pergunta $number.';
        }
        if (text.length > maxOptionText) {
          return 'A alternativa ${j + 1} da pergunta $number passa de '
              '$maxOptionText caracteres.';
        }
      }
      if (question.options.where((o) => o.correct).length != 1) {
        return 'Marque exatamente uma alternativa correta na pergunta $number.';
      }
    }
    if (videoUrl case final url?) {
      if (url.trim().isEmpty) {
        return 'Informe o link do vídeo ou desmarque "Adicionar Vídeo".';
      }
      if (youtubeVideoId(url) == null) {
        return 'Informe um link válido do YouTube.';
      }
      if (questions.isEmpty) {
        return 'Adicione pelo menos uma pergunta para incluir um vídeo.';
      }
    }
    return null;
  }
}

/// A task's quiz as its author sees it, with the answers.
@freezed
abstract class AuthoredQuiz with _$AuthoredQuiz {
  const factory AuthoredQuiz({
    @Default(QuizDraft()) QuizDraft quiz,

    /// Someone already answered it, so it can no longer change.
    @Default(false) bool locked,
  }) = _AuthoredQuiz;
}
