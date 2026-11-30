import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/app_exception.dart';
import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../my_tasks/view_model/my_tasks_view_model.dart';
import '../../tasks/view_model/task_list_view_model.dart';
import 'quiz_state.dart';

/// Answering one assignment's quiz: watch its video (when it has one), pick an
/// option per question, move between questions, send them all, and try again
/// after a fail.
///
/// The server grades; this only collects the answers and shows its verdict.
class QuizViewModel extends AsyncNotifier<QuizState> {
  QuizViewModel(this.assignmentId);

  final String assignmentId;

  static const _unanswered = ApiException(
    'Responda todas as perguntas antes de enviar.',
    statusCode: 400,
  );

  @override
  Future<QuizState> build() async {
    ref.watch(sessionProvider.select((session) => session.value?.username));
    final result = await ref
        .read(assignmentRepositoryProvider)
        .getQuiz(assignmentId);
    return switch (result) {
      Ok(:final value) => QuizState(
        quiz: value,
        showingVideo: value.hasVideo && !value.isCompleted,
      ),
      Error(:final error) => throw error,
    };
  }

  QuizState? get _state => state.value;

  void _update(QuizState Function(QuizState state) change) {
    final current = _state;
    if (current != null) state = AsyncData(change(current));
  }

  /// Picks [optionId] for the question on screen.
  void select(String optionId) => _update((s) {
    final question = s.currentQuestion;
    if (question == null || s.result != null || s.isSubmitting) return s;
    return s.copyWith(
      answers: {...s.answers, question.id: optionId},
      errorMessage: null,
    );
  });

  /// Leaves the video for the questions, where they were left.
  void startQuiz() => _update((s) => s.copyWith(showingVideo: false));

  /// Back to the video, keeping every answer picked so far.
  void watchVideo() => _update(
    (s) =>
        !s.quiz.hasVideo || s.isSubmitting ? s : s.copyWith(showingVideo: true),
  );

  void next() =>
      _update((s) => s.isLast ? s : s.copyWith(current: s.current + 1));

  void previous() =>
      _update((s) => s.isFirst ? s : s.copyWith(current: s.current - 1));

  /// Sends every answer for grading. Passing completes the assignment, so the
  /// task lists are reloaded to show it.
  Future<Result<QuizResult>> submit() async {
    final current = _state;
    if (current == null || current.isSubmitting || current.result != null) {
      return const Result.error(_unanswered);
    }
    if (!current.allAnswered) {
      _update((s) => s.copyWith(errorMessage: _unanswered.message));
      return const Result.error(_unanswered);
    }

    _update((s) => s.copyWith(isSubmitting: true, errorMessage: null));
    final result = await ref
        .read(assignmentRepositoryProvider)
        .submit(assignmentId, current.answers);

    switch (result) {
      case Ok(:final value):
        _update(
          (s) => s.copyWith(
            isSubmitting: false,
            result: value,
            quiz: s.quiz.copyWith(
              status: value.assignmentStatus,
              attempts: s.quiz.attempts + 1,
              bestScore: (s.quiz.bestScore ?? -1) > value.score
                  ? s.quiz.bestScore
                  : value.score,
            ),
          ),
        );
        // The attempt shows on My Tasks, and may have moved the task's card
        ref
          ..invalidate(myTasksProvider)
          ..invalidate(taskListProvider);
      case Error(:final error):
        _update(
          (s) => s.copyWith(
            isSubmitting: false,
            errorMessage: errorMessageFor(error),
          ),
        );
    }
    return result;
  }

  /// Starts over after a failed attempt: every answer cleared, back to the
  /// first question, and to the video first when there is one.
  void retry() => _update((s) {
    if (s.quiz.status == AssignmentStatus.completed) return s;
    return s.copyWith(
      answers: const {},
      current: 0,
      result: null,
      errorMessage: null,
      showingVideo: s.quiz.hasVideo,
    );
  });
}

final quizProvider = AsyncNotifierProvider.autoDispose
    .family<QuizViewModel, QuizState, String>(QuizViewModel.new);
