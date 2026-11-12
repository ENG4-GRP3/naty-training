import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/assignment.dart';
import 'package:training/domain/models/quiz.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/ui/tasks/view_model/task_list_view_model.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeTaskRepository repository;
  late ProviderContainer container;

  // First seeded task: "Gestão de tarefas", pending, five open steps
  const taskId = 'task-1';

  setUp(() async {
    authRepository = FakeAuthRepository(session: sessionFor('Natália'));
    repository = FakeTaskRepository();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepository),
        taskRepositoryProvider.overrideWithValue(repository),
      ],
    );
    container.listen(taskListProvider, (_, _) {});
    await container.read(taskListProvider.future);
  });

  tearDown(() async {
    container.dispose();
    await authRepository.dispose();
  });

  TaskListViewModel viewModel() => container.read(taskListProvider.notifier);

  Task current() =>
      container.read(taskListProvider).value!.firstWhere((t) => t.id == taskId);

  test('a step shows as ticked before the server answers', () async {
    repository.gate = Completer<void>();

    final pending = viewModel().toggleStep(taskId, 0);
    expect(current().steps.first.done, isTrue);

    repository.gate!.complete();
    expect((await pending).isOk, isTrue);
    expect(current().steps.first.done, isTrue);
  });

  test('a rejected change is put back and reported', () async {
    repository.failure = const NetworkException();

    final result = await viewModel().toggleStep(taskId, 0);

    expect(result.isError, isTrue);
    expect(current().steps.first.done, isFalse);
  });

  test('quick changes to one task reach the server in order', () async {
    repository.gate = Completer<void>();

    final first = viewModel().toggleStep(taskId, 0);
    final second = viewModel().toggleStep(taskId, 1);
    repository.gate!.complete();
    await Future.wait([first, second]);

    // The second write builds on the first, so nothing is lost when a PUT
    // replaces the whole task
    expect(repository.writes.map((t) => t.steps.take(2).map((s) => s.done)), [
      [true, false],
      [true, true],
    ]);
    expect(current().steps.take(2).every((s) => s.done), isTrue);
  });

  test('finishing every step moves the task to trained', () async {
    for (var i = 0; i < current().steps.length; i++) {
      await viewModel().toggleStep(taskId, i);
    }

    expect(current().status, TaskStatus.trained);
    expect(repository.writes.last.status, TaskStatus.trained);
  });

  test('scheduling sets the status and the date together', () async {
    final date = DateTime(2026, 12, 1);

    await viewModel().setStatus(taskId, TaskStatus.scheduled, completeAt: date);

    expect(current().status, TaskStatus.scheduled);
    expect(current().completeAt, date);
  });

  test('a delete the server refuses brings the task back in place', () async {
    final before = container.read(taskListProvider).value!;
    repository.failure = const ForbiddenException();

    final result = await viewModel().delete(taskId);

    expect(result.isError, isTrue);
    expect(container.read(taskListProvider).value, before);
  });

  test('a created task joins the list with its server id', () async {
    final result = await viewModel().create(
      const TaskDraft(
        name: 'Treinar o financeiro',
        businessId: 'business-business',
        queues: ['Comercial'],
      ),
    );

    final created = result.valueOrNull!;
    expect(created.status, TaskStatus.pending);
    expect(container.read(taskListProvider).value, contains(created));
  });

  test('signing in as someone else reloads the tasks', () async {
    final loads = repository.loadCount;

    await authRepository.signOut();
    await authRepository.signIn(username: 'Carlos', password: 'correct');
    await container.read(taskListProvider.future);

    expect(repository.loadCount, greaterThan(loads));
  });

  group('assignment and quiz', () {
    const suporte = TaskAssignee(
      type: AssigneeType.queue,
      id: 'department-Suporte',
      name: 'Suporte',
    );
    const quiz = QuizDraft(
      questions: [
        QuestionDraft(
          statement: 'Onde fica o cadastro?',
          options: [
            OptionDraft(text: 'No menu', correct: true),
            OptionDraft(text: 'Na busca'),
          ],
        ),
      ],
    );

    TaskDraft draftOf(Task task, {TaskAssignee? assignee, QuizDraft? quiz}) =>
        TaskDraft(
          name: task.name,
          businessId: task.businessId!,
          businessName: task.businessName,
          responsible: task.responsible,
          queues: task.queues,
          steps: task.steps,
          scheduledFor: task.completeAt,
          assignee: assignee,
          quiz: quiz,
        );

    test(
      'an edit saves the task, then who it goes to, then its quiz',
      () async {
        final result = await viewModel().edit(
          taskId,
          draftOf(current(), assignee: suporte, quiz: quiz),
        );

        expect(result.isOk, isTrue);
        expect(repository.requests, ['update', 'assign', 'saveQuiz']);
        expect(current().assignee, suporte);
        expect(current().quizQuestionCount, 1);
        // Carlos and Marina are in Suporte
        expect(current().progress.assigned, 2);
      },
    );

    test('an edit that leaves both alone sends only the task', () async {
      await viewModel().edit(taskId, draftOf(current()));

      expect(repository.requests, ['update']);
    });

    test('a failed assignment stops before the quiz and is reported', () async {
      repository
        ..failure = const ApiException('A fila selecionada não existe mais.')
        ..failOnly = 'assign';

      final result = await viewModel().edit(
        taskId,
        draftOf(current(), assignee: suporte, quiz: quiz),
      );

      expect(result.isError, isTrue);
      expect(repository.requests, ['update', 'assign']);
      expect(current().assignee, isNull);
    });

    test(
      'a new task is created with its assignee and quiz in one go',
      () async {
        final result = await viewModel().create(
          draftOf(current(), assignee: suporte, quiz: quiz),
        );

        expect(repository.requests, ['create']);
        expect(repository.created?.quiz, quiz);
        final created = result.valueOrNull!;
        expect(created.assignee, suporte);
        expect(created.hasQuiz, isTrue);
      },
    );
  });
}
