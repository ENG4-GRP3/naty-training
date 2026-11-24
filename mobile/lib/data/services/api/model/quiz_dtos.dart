// freezed copies @JsonSerializable from the factory onto the generated class,
// which is where json_serializable reads it; the analyzer can't see that
// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../domain/models/quiz.dart';
import 'assignment_wire_format.dart';
import 'task_wire_format.dart';

part 'quiz_dtos.freezed.dart';
part 'quiz_dtos.g.dart';

/// `QuizResponse.Option`. [correct] is only sent to the quiz's author.
@freezed
abstract class QuizOptionDto with _$QuizOptionDto {
  const factory QuizOptionDto({
    required String id,
    required String text,
    bool? correct,
  }) = _QuizOptionDto;

  factory QuizOptionDto.fromJson(Map<String, dynamic> json) =>
      _$QuizOptionDtoFromJson(json);
}

/// `QuizResponse.Question`.
@freezed
abstract class QuizQuestionDto with _$QuizQuestionDto {
  const factory QuizQuestionDto({
    required String id,
    required String statement,
    @Default(<QuizOptionDto>[]) List<QuizOptionDto> options,
  }) = _QuizQuestionDto;

  const QuizQuestionDto._();

  factory QuizQuestionDto.fromJson(Map<String, dynamic> json) =>
      _$QuizQuestionDtoFromJson(json);

  QuizQuestion toDomain() => QuizQuestion(
    id: id,
    statement: statement,
    options: [for (final o in options) QuizOption(id: o.id, text: o.text)],
  );

  QuestionDraft toDraft() => QuestionDraft(
    statement: statement,
    options: [
      for (final o in options)
        OptionDraft(text: o.text, correct: o.correct ?? false),
    ],
  );
}

/// `GET`/`PUT /task/{id}/quiz` (`com.naty.training.dto.QuizResponse`).
@freezed
abstract class TaskQuizDto with _$TaskQuizDto {
  const factory TaskQuizDto({
    String? taskId,
    @Default(<QuizQuestionDto>[]) List<QuizQuestionDto> questions,
    @Default(false) bool locked,

    /// The canonical YouTube link shown before the questions, or null.
    String? videoUrl,
  }) = _TaskQuizDto;

  const TaskQuizDto._();

  factory TaskQuizDto.fromJson(Map<String, dynamic> json) =>
      _$TaskQuizDtoFromJson(json);

  AuthoredQuiz toDomain() => AuthoredQuiz(
    quiz: QuizDraft(
      questions: [for (final q in questions) q.toDraft()],
      videoUrl: videoUrl,
    ),
    locked: locked,
  );
}

/// `GET /user/me/assignments/{id}/quiz`
/// (`com.naty.training.dto.AssignmentQuizResponse`).
@freezed
abstract class AssignmentQuizDto with _$AssignmentQuizDto {
  const factory AssignmentQuizDto({
    required String assignmentId,
    required String taskId,
    required String taskName,
    required String status,
    @Default(0) int attempts,
    int? bestScore,
    @Default(quizPassPercent) int passPercent,
    @Default(<QuizQuestionDto>[]) List<QuizQuestionDto> questions,

    /// The canonical YouTube link to watch before answering, or null.
    String? videoUrl,
  }) = _AssignmentQuizDto;

  const AssignmentQuizDto._();

  factory AssignmentQuizDto.fromJson(Map<String, dynamic> json) =>
      _$AssignmentQuizDtoFromJson(json);

  Quiz toDomain() => Quiz(
    assignmentId: assignmentId,
    taskId: taskId,
    taskName: taskName,
    status: AssignmentWireFormat.decodeStatus(status),
    attempts: attempts,
    bestScore: bestScore,
    passPercent: passPercent,
    questions: [for (final q in questions) q.toDomain()],
    videoUrl: videoUrl,
  );
}

/// Body of `PUT /task/{id}/quiz`, and the `quiz` of `POST /task`
/// (`com.naty.training.dto.QuizRequest`).
@freezed
abstract class QuizRequestDto with _$QuizRequestDto {
  @JsonSerializable(explicitToJson: true)
  const factory QuizRequestDto({
    required List<QuestionRequestDto> questions,

    /// A YouTube link shown before the questions; left out for none.
    @JsonKey(includeIfNull: false) String? videoUrl,
  }) = _QuizRequestDto;

  factory QuizRequestDto.fromJson(Map<String, dynamic> json) =>
      _$QuizRequestDtoFromJson(json);

  factory QuizRequestDto.fromDraft(QuizDraft draft) => QuizRequestDto(
    questions: [
      for (final question in draft.questions)
        QuestionRequestDto(
          statement: question.statement.trim(),
          options: [
            for (final option in question.options)
              OptionRequestDto(
                text: option.text.trim(),
                correct: option.correct,
              ),
          ],
        ),
    ],
    videoUrl: switch (draft.videoUrl?.trim()) {
      final String url when url.isNotEmpty => url,
      _ => null,
    },
  );
}

@freezed
abstract class QuestionRequestDto with _$QuestionRequestDto {
  @JsonSerializable(explicitToJson: true)
  const factory QuestionRequestDto({
    required String statement,
    required List<OptionRequestDto> options,
  }) = _QuestionRequestDto;

  factory QuestionRequestDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionRequestDtoFromJson(json);
}

@freezed
abstract class OptionRequestDto with _$OptionRequestDto {
  const factory OptionRequestDto({
    required String text,
    required bool correct,
  }) = _OptionRequestDto;

  factory OptionRequestDto.fromJson(Map<String, dynamic> json) =>
      _$OptionRequestDtoFromJson(json);
}

/// Body of `POST /user/me/assignments/{id}/attempts`.
@freezed
abstract class QuizAttemptRequestDto with _$QuizAttemptRequestDto {
  @JsonSerializable(explicitToJson: true)
  const factory QuizAttemptRequestDto({required List<AnswerDto> answers}) =
      _QuizAttemptRequestDto;

  factory QuizAttemptRequestDto.fromJson(Map<String, dynamic> json) =>
      _$QuizAttemptRequestDtoFromJson(json);

  /// [answers] maps each question id to the chosen option id.
  factory QuizAttemptRequestDto.fromAnswers(Map<String, String> answers) =>
      QuizAttemptRequestDto(
        answers: [
          for (final MapEntry(:key, :value) in answers.entries)
            AnswerDto(questionId: key, optionId: value),
        ],
      );
}

@freezed
abstract class AnswerDto with _$AnswerDto {
  const factory AnswerDto({
    required String questionId,
    required String optionId,
  }) = _AnswerDto;

  factory AnswerDto.fromJson(Map<String, dynamic> json) =>
      _$AnswerDtoFromJson(json);
}

@freezed
abstract class QuestionResultDto with _$QuestionResultDto {
  const factory QuestionResultDto({
    required String questionId,
    required bool correct,
  }) = _QuestionResultDto;

  factory QuestionResultDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionResultDtoFromJson(json);
}

/// Mirrors `com.naty.training.dto.QuizAttemptResponse`.
@freezed
abstract class QuizAttemptResultDto with _$QuizAttemptResultDto {
  const factory QuizAttemptResultDto({
    String? attemptId,
    required int correct,
    required int total,
    required int score,
    required bool passed,
    @Default(quizPassPercent) int passPercent,
    @Default(<QuestionResultDto>[]) List<QuestionResultDto> results,
    required String assignmentStatus,
    required String taskStatus,
  }) = _QuizAttemptResultDto;

  const QuizAttemptResultDto._();

  factory QuizAttemptResultDto.fromJson(Map<String, dynamic> json) =>
      _$QuizAttemptResultDtoFromJson(json);

  QuizResult toDomain() => QuizResult(
    correct: correct,
    total: total,
    score: score,
    passed: passed,
    passPercent: passPercent,
    correctByQuestion: {for (final r in results) r.questionId: r.correct},
    assignmentStatus: AssignmentWireFormat.decodeStatus(assignmentStatus),
    taskStatus: TaskWireFormat.decodeStatus(taskStatus),
  );
}
