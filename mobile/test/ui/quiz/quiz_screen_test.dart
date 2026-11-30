import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/assignment/assignment_repository_mock.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/routing/routes.dart';
import 'package:training/ui/my_tasks/widgets/my_tasks_screen.dart';
import 'package:training/ui/quiz/widgets/quiz_video_player.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeAssignmentRepository repository;

  setUp(() {
    authRepository = FakeAuthRepository(
      session: sessionFor('Maria', role: UserRole.user),
    );
    repository = FakeAssignmentRepository();
  });
  tearDown(() => authRepository.dispose());

  Future<void> pumpMyTasks(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          assignmentRepositoryProvider.overrideWithValue(repository),
          taskRepositoryProvider.overrideWithValue(FakeTaskRepository()),
          // flutter_test has no webview for the real YouTube player
          quizVideoPlayerProvider.overrideWithValue(
            (videoId) => Text('player:$videoId'),
          ),
        ],
        // Through the real router, so opening a quiz pushes its route
        child: MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: const MyTasksScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Picks the right option on screen for [questionId], or a wrong one.
  /// Taps the right option of the question on screen, or a wrong one. Reads
  /// the seed directly: awaiting the mock's delay would need a pump.
  Future<void> pick(
    WidgetTester tester,
    String assignmentId, {
    required bool right,
  }) async {
    final seeded = seedAssignments().firstWhere(
      (a) => a.assignment.id == assignmentId,
    );
    final correct = seeded.correctOptions;
    final quiz = (questions: seeded.questions);
    final heading = find.textContaining('Pergunta ');
    final index =
        int.parse(
          RegExp(
            r'Pergunta (\d+)',
          ).firstMatch(tester.widget<Text>(heading).data!)!.group(1)!,
        ) -
        1;
    final question = quiz.questions[index];
    final option = question.options.firstWhere(
      (o) => (o.id == correct[question.id]) == right,
    );
    await tester.tap(find.text(option.text));
    await tester.pump();
  }

  testWidgets('lists my tasks, unfinished first', (tester) async {
    await pumpMyTasks(tester);

    expect(find.text('Minhas Tarefas'), findsOneWidget);
    expect(find.text('Uso do Kanban'), findsOneWidget);
    expect(find.text('Cadastro de clientes'), findsOneWidget);
    expect(find.text('Relatórios gerenciais'), findsOneWidget);
    expect(find.text('Treinamento em vídeo'), findsOneWidget);
    expect(find.text('Responder questionário'), findsNWidgets(2));
    expect(find.text('Tentar novamente'), findsOneWidget);
    expect(find.text('Ver resultado'), findsOneWidget);
    expect(find.textContaining('melhor nota 50%'), findsOneWidget);
  });

  testWidgets('a task without a quiz says so instead of opening one', (
    tester,
  ) async {
    await pumpMyTasks(tester);

    await tester.ensureVisible(find.text('Boas-vindas à plataforma'));
    await tester.tap(find.text('Boas-vindas à plataforma'));
    await tester.pump();

    expect(find.textContaining('ainda não tem questionário'), findsOneWidget);
  });

  testWidgets('answering every question right shows Aprovado', (tester) async {
    await pumpMyTasks(tester);
    await tester.tap(find.text('Uso do Kanban'));
    await tester.pumpAndSettle();

    expect(find.text('Pergunta 1 de 4'), findsOneWidget);
    // Next stays off until the question is answered
    final next = find.widgetWithText(FilledButton, 'Próxima');
    expect(tester.widget<FilledButton>(next).onPressed, isNull);

    for (var i = 0; i < 3; i++) {
      await pick(tester, 'assignment-kanban', right: true);
      await tester.tap(find.text('Próxima'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Responda todas (3/4)'), findsOneWidget);
    await pick(tester, 'assignment-kanban', right: true);
    await tester.tap(find.text('Enviar respostas'));
    await tester.pumpAndSettle();

    expect(find.text('Aprovado!'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsNothing);

    // Back on the list, it now shows as passed
    await tester.tap(find.text('Voltar para minhas tarefas'));
    await tester.pumpAndSettle();
    expect(find.text('Ver resultado'), findsNWidgets(2));
  });

  testWidgets('a fail explains the rule and offers to try again', (
    tester,
  ) async {
    await pumpMyTasks(tester);
    await tester.tap(find.text('Cadastro de clientes'));
    await tester.pumpAndSettle();

    await pick(tester, 'assignment-cadastro', right: true);
    await tester.tap(find.text('Próxima'));
    await tester.pumpAndSettle();
    await pick(tester, 'assignment-cadastro', right: false);
    await tester.tap(find.text('Enviar respostas'));
    await tester.pumpAndSettle();

    expect(find.text('Não foi desta vez'), findsOneWidget);
    expect(find.textContaining('mais de 70%'), findsOneWidget);
    // One right, one wrong
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Pergunta 1 de 2'), findsOneWidget);
  });

  Future<void> openVideoQuiz(WidgetTester tester) async {
    await pumpMyTasks(tester);
    await tester.ensureVisible(find.text('Treinamento em vídeo'));
    await tester.tap(find.text('Treinamento em vídeo'));
    await tester.pumpAndSettle();
  }

  testWidgets('a quiz with a video opens on it, and it can be skipped', (
    tester,
  ) async {
    await openVideoQuiz(tester);

    expect(find.text('Assista ao vídeo antes de responder'), findsOneWidget);
    expect(find.text('player:aqz-KE-bpKQ'), findsOneWidget);
    expect(find.textContaining('Pergunta '), findsNothing);
    // Nothing has to be watched first
    final start = find.widgetWithText(FilledButton, 'Responder questionário');
    expect(tester.widget<FilledButton>(start).onPressed, isNotNull);

    await tester.tap(start);
    await tester.pumpAndSettle();

    expect(find.text('Pergunta 1 de 2'), findsOneWidget);
    expect(find.text('player:aqz-KE-bpKQ'), findsNothing);
    expect(find.text('Rever vídeo'), findsOneWidget);
  });

  testWidgets('watching the video again keeps the answers', (tester) async {
    await openVideoQuiz(tester);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Responder questionário'),
    );
    await tester.pumpAndSettle();
    await pick(tester, 'assignment-video', right: true);

    await tester.tap(find.text('Rever vídeo'));
    await tester.pumpAndSettle();
    expect(find.text('player:aqz-KE-bpKQ'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilledButton, 'Voltar ao questionário'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pergunta 1 de 2'), findsOneWidget);
    // Still answered, so Próxima is on
    final next = find.widgetWithText(FilledButton, 'Próxima');
    expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
  });

  testWidgets('a quiz without a video opens on its questions', (tester) async {
    await pumpMyTasks(tester);
    await tester.tap(find.text('Uso do Kanban'));
    await tester.pumpAndSettle();

    expect(find.text('Pergunta 1 de 4'), findsOneWidget);
    expect(find.text('Rever vídeo'), findsNothing);
  });

  testWidgets('a passed quiz opens read-only', (tester) async {
    await pumpMyTasks(tester);
    await tester.tap(find.text('Relatórios gerenciais'));
    await tester.pumpAndSettle();

    expect(find.text('Você já foi aprovado'), findsOneWidget);
    expect(find.textContaining('Melhor nota: 100%'), findsOneWidget);
  });

  testWidgets('the quiz route without an assignment is not found', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        // Only this route; `initialRoute` would push login under it too
        onGenerateInitialRoutes: (_) => [
          AppRouter.onGenerateRoute(const RouteSettings(name: Routes.quiz)),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('No route defined'), findsOneWidget);
  });
}
