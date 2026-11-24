import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/assignment/assignment_repository_mock.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/assignment.dart';
import 'package:training/domain/models/quiz.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/ui/my_tasks/view_model/my_tasks_view_model.dart';
import 'package:training/ui/quiz/view_model/quiz_state.dart';
import 'package:training/ui/quiz/view_model/quiz_view_model.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeAssignmentRepository repository;
  late ProviderContainer container;

  // Four questions, nothing answered yet
  const assignmentId = 'assignment-kanban';
  final provider = quizProvider(assignmentId);

  setUp(() async {
    authRepository = FakeAuthRepository(
      session: sessionFor('Maria', role: UserRole.user),
    );
    repository = FakeAssignmentRepository();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepository),
        assignmentRepositoryProvider.overrideWithValue(repository),
        taskRepositoryProvider.overrideWithValue(FakeTaskRepository()),
      ],
    );
    container.listen(provider, (_, _) {});
    container.listen(myTasksProvider, (_, _) {});
    await container.read(provider.future);
    await container.read(myTasksProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await authRepository.dispose();
  });

  QuizViewModel viewModel() => container.read(provider.notifier);
  QuizState state() => container.read(provider).value!;

  /// Answers every question, the first [right] of them correctly.
  void answer({required int right}) {
    final correct = correctAnswersOf(assignmentId);
    for (var i = 0; i < state().questionCount; i++) {
      final question = state().currentQuestion!;
      final rightOption = correct[question.id]!;
      final wrongOption = question.options
          .firstWhere((o) => o.id != rightOption)
          .id;
      viewModel().select(i < right ? rightOption : wrongOption);
      viewModel().next();
    }
  }

  test('loads the quiz on its first question', () {
    expect(state().questionCount, 4);
    expect(state().current, 0);
    expect(state().canSubmit, isFalse);
  });

  test('moving between questions keeps each answer', () {
    final first = state().currentQuestion!;
    viewModel().select(first.options.last.id);
    viewModel().next();
    viewModel().previous();

    expect(state().currentAnswer, first.options.last.id);
    expect(state().answeredCount, 1);
  });

  test('nothing is sent until every question is answered', () async {
    viewModel().select(state().currentQuestion!.options.first.id);

    final result = await viewModel().submit();

    expect(result.isError, isTrue);
    expect(repository.submissions, isEmpty);
    expect(
      state().errorMessage,
      'Responda todas as perguntas antes de enviar.',
    );
  });

  test('2 of 4 fails, and trying again starts over', () async {
    answer(right: 2);
    expect(state().canSubmit, isTrue);

    final result = await viewModel().submit();

    expect(result.valueOrNull!.passed, isFalse);
    expect(state().result!.score, 50);
    expect(state().quiz.attempts, 1);
    expect(state().quiz.status, AssignmentStatus.inProgress);

    viewModel().retry();
    expect(state().result, isNull);
    expect(state().answers, isEmpty);
    expect(state().current, 0);
  });

  test('4 of 4 passes and reloads my tasks', () async {
    final loadsBefore = repository.loadCount;
    answer(right: 4);

    final result = await viewModel().submit();

    expect(result.valueOrNull!.passed, isTrue);
    expect(state().quiz.status, AssignmentStatus.completed);
    await container.read(myTasksProvider.future);
    expect(repository.loadCount, greaterThan(loadsBefore));
    final mine = container.read(myTasksProvider).value!;
    expect(mine.firstWhere((a) => a.id == assignmentId).isCompleted, isTrue);

    // A passed quiz can't be retried
    viewModel().retry();
    expect(state().result, isNotNull);
  });

  test('a failed submission keeps the answers and says why', () async {
    repository.failure = const NetworkException();
    answer(right: 4);

    final result = await viewModel().submit();

    expect(result.isError, isTrue);
    expect(state().isSubmitting, isFalse);
    expect(state().answeredCount, 4);
    expect(state().errorMessage, 'Erro ao conectar com o servidor.');
  });

  test('answers can not change while the attempt is being graded', () async {
    repository.gate = Completer<void>();
    answer(right: 4);
    final pending = viewModel().submit();
    expect(state().isSubmitting, isTrue);

    viewModel().previous();
    final shown = state().currentQuestion!;
    final before = state().answers[shown.id];
    viewModel().select(
      shown.options.last.id == before
          ? shown.options.first.id
          : shown.options.last.id,
    );
    expect(state().answers[shown.id], before);

    repository.gate!.complete();
    await pending;
  });

  test('a quiz without a video opens on its questions', () {
    expect(state().showingVideo, isFalse);
    viewModel().watchVideo();
    expect(state().showingVideo, isFalse);
  });

  group('with a video', () {
    const videoAssignmentId = 'assignment-video';
    final videoProvider = quizProvider(videoAssignmentId);
    late ProviderContainer videoContainer;

    Future<void> open(FakeAssignmentRepository repo, String id) async {
      videoContainer = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          assignmentRepositoryProvider.overrideWithValue(repo),
          taskRepositoryProvider.overrideWithValue(FakeTaskRepository()),
        ],
      );
      addTearDown(videoContainer.dispose);
      videoContainer.listen(quizProvider(id), (_, _) {});
      await videoContainer.read(quizProvider(id).future);
    }

    QuizViewModel video() => videoContainer.read(videoProvider.notifier);
    QuizState videoState() => videoContainer.read(videoProvider).value!;

    test('opens on the video', () async {
      await open(FakeAssignmentRepository(), videoAssignmentId);

      expect(videoState().showingVideo, isTrue);
      expect(videoState().quiz.videoUrl, mockQuizVideoUrl);
      expect(videoState().quiz.videoId, 'aqz-KE-bpKQ');
    });

    test('going back to the video keeps every answer', () async {
      await open(FakeAssignmentRepository(), videoAssignmentId);
      video().startQuiz();
      expect(videoState().showingVideo, isFalse);

      final first = videoState().currentQuestion!;
      video().select(first.options.first.id);
      video().next();
      video().watchVideo();
      expect(videoState().showingVideo, isTrue);

      video().startQuiz();
      expect(videoState().current, 1);
      expect(videoState().answers[first.id], first.options.first.id);
    });

    test('a retry starts on the video again', () async {
      await open(FakeAssignmentRepository(), videoAssignmentId);
      video().startQuiz();
      for (var i = 0; i < videoState().questionCount; i++) {
        final question = videoState().currentQuestion!;
        final right = correctAnswersOf(videoAssignmentId)[question.id];
        video().select(question.options.firstWhere((o) => o.id != right).id);
        video().next();
      }
      final result = await video().submit();
      expect(result.isError, isFalse);
      expect(videoState().result?.passed, isFalse);

      video().retry();

      expect(videoState().showingVideo, isTrue);
      expect(videoState().answers, isEmpty);
    });

    test('a passed quiz with a video opens on its result', () async {
      const id = 'assignment-done';
      final seed = MockAssignment(
        assignment: const MyAssignment(
          id: id,
          taskId: 'task-done',
          taskName: 'Concluída',
          taskStatus: TaskStatus.trained,
          status: AssignmentStatus.completed,
          attempts: 1,
          bestScore: 100,
          questionCount: 1,
        ),
        questions: const [
          QuizQuestion(
            id: 'q',
            statement: 'P',
            options: [
              QuizOption(id: 'a', text: 'A'),
              QuizOption(id: 'b', text: 'B'),
            ],
          ),
        ],
        correctOptions: const {'q': 'a'},
        videoUrl: mockQuizVideoUrl,
      );
      await open(FakeAssignmentRepository(seed: [seed]), id);
      final done = quizProvider(id);
      QuizState doneState() => videoContainer.read(done).value!;

      expect(doneState().showingVideo, isFalse);
      // It can still be watched
      videoContainer.read(done.notifier).watchVideo();
      expect(doneState().showingVideo, isTrue);
    });
  });
}
