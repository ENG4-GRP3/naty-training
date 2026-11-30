import '../../../domain/models/app_exception.dart';
import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../domain/models/task.dart';
import '../../../utils/result.dart';
import 'assignment_repository.dart';

/// In-memory [AssignmentRepository] for `USE_MOCKS=true` and for tests.
///
/// Grades attempts with the same rule as the server ([quizPasses]), and keeps
/// each person's progress for the life of the instance.
class AssignmentRepositoryMock implements AssignmentRepository {
  AssignmentRepositoryMock({
    this.latency = const Duration(milliseconds: 400),
    List<MockAssignment>? seed,
  }) : _assignments = {
         for (final a in seed ?? seedAssignments()) a.assignment.id: a,
       };

  final Duration latency;
  final Map<String, MockAssignment> _assignments;

  @override
  Future<Result<List<MyAssignment>>> getMine() async {
    await Future<void>.delayed(latency);
    final mine = [for (final a in _assignments.values) a.assignment]
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return (b.assignedAt ?? DateTime(0)).compareTo(
          a.assignedAt ?? DateTime(0),
        );
      });
    return Result.ok(mine);
  }

  @override
  Future<Result<Quiz>> getQuiz(String assignmentId) async {
    await Future<void>.delayed(latency);
    final entry = _assignments[assignmentId];
    if (entry == null) return const Result.error(_notFound);
    final a = entry.assignment;
    return Result.ok(
      Quiz(
        assignmentId: a.id,
        taskId: a.taskId,
        taskName: a.taskName,
        status: a.status,
        attempts: a.attempts,
        bestScore: a.bestScore,
        questions: entry.questions,
        videoUrl: entry.videoUrl,
      ),
    );
  }

  @override
  Future<Result<QuizResult>> submit(
    String assignmentId,
    Map<String, String> answers,
  ) async {
    await Future<void>.delayed(latency);
    final entry = _assignments[assignmentId];
    if (entry == null) return const Result.error(_notFound);
    if (entry.assignment.isCompleted) return const Result.error(_alreadyPassed);
    if (entry.questions.any((q) => !answers.containsKey(q.id))) {
      return const Result.error(_unanswered);
    }

    final correctByQuestion = {
      for (final q in entry.questions)
        q.id: answers[q.id] == entry.correctOptions[q.id],
    };
    final correct = correctByQuestion.values.where((ok) => ok).length;
    final total = entry.questions.length;
    final score = quizScore(correct, total);
    final passed = quizPasses(correct, total);

    final before = entry.assignment;
    final status = passed
        ? AssignmentStatus.completed
        : AssignmentStatus.inProgress;
    final taskStatus = passed
        ? TaskStatus.trained
        : (before.taskStatus == TaskStatus.pending ||
                  before.taskStatus == TaskStatus.scheduled
              ? TaskStatus.inTraining
              : before.taskStatus);
    _assignments[assignmentId] = entry.copyWith(
      before.copyWith(
        status: status,
        taskStatus: taskStatus,
        attempts: before.attempts + 1,
        bestScore: before.bestScore == null || score > before.bestScore!
            ? score
            : before.bestScore,
        completedAt: passed ? DateTime.now() : null,
      ),
    );

    return Result.ok(
      QuizResult(
        correct: correct,
        total: total,
        score: score,
        passed: passed,
        correctByQuestion: correctByQuestion,
        assignmentStatus: status,
        taskStatus: taskStatus,
      ),
    );
  }

  static const _notFound = ApiException(
    'Atribuição não encontrada',
    statusCode: 404,
  );
  static const _alreadyPassed = ApiException(
    'Você já foi aprovado neste questionário.',
    statusCode: 409,
  );
  static const _unanswered = ApiException(
    'Responda todas as perguntas antes de enviar.',
    statusCode: 400,
  );
}

/// One seeded assignment, with the answers the mock grades against.
class MockAssignment {
  const MockAssignment({
    required this.assignment,
    this.questions = const [],
    this.correctOptions = const {},
    this.videoUrl,
  });

  final MyAssignment assignment;
  final List<QuizQuestion> questions;

  /// The video to watch before answering, or null.
  final String? videoUrl;

  /// The correct option id of each question, by question id.
  final Map<String, String> correctOptions;

  MockAssignment copyWith(MyAssignment assignment) => MockAssignment(
    assignment: assignment,
    questions: questions,
    correctOptions: correctOptions,
    videoUrl: videoUrl,
  );
}

/// A pending quiz, one being retried, a passed one, a task with no quiz, and a
/// pending quiz with a video to watch first.
List<MockAssignment> seedAssignments() {
  final today = DateTime.now();

  /// [questions] as (statement, options); the first option is the right one.
  MockAssignment quizFor(
    MyAssignment assignment,
    List<(String, List<String>)> questions, {
    String? videoUrl,
  }) {
    final built = <QuizQuestion>[];
    final correct = <String, String>{};
    for (var i = 0; i < questions.length; i++) {
      final (statement, options) = questions[i];
      final questionId = '${assignment.id}-q$i';
      built.add(
        QuizQuestion(
          id: questionId,
          statement: statement,
          options: [
            for (var j = 0; j < options.length; j++)
              QuizOption(id: '$questionId-o$j', text: options[j]),
          ],
        ),
      );
      correct[questionId] = '$questionId-o0';
    }
    return MockAssignment(
      assignment: assignment.copyWith(questionCount: built.length),
      questions: built,
      correctOptions: correct,
      videoUrl: videoUrl,
    );
  }

  return [
    quizFor(
      MyAssignment(
        id: 'assignment-kanban',
        taskId: 'task-1',
        taskName: 'Uso do Kanban',
        businessName: 'Distribuidora Norte',
        taskStatus: TaskStatus.pending,
        status: AssignmentStatus.pending,
        assignedAt: today.subtract(const Duration(days: 1)),
      ),
      [
        (
          'Como se move um card para outra etapa?',
          ['Arrastando o card', 'Excluindo e recriando', 'Pelo menu Perfil'],
        ),
        (
          'Onde ficam as tarefas canceladas?',
          ['No botão Canceladas', 'No Dashboard', 'Elas são apagadas'],
        ),
        (
          'O que marca uma etapa como concluída?',
          ['Tocar no círculo da etapa', 'Renomear a etapa', 'Mudar a data'],
        ),
        (
          'Quem vê o histórico de uma tarefa?',
          ['Quem tem acesso à tarefa', 'Ninguém', 'Só o suporte técnico'],
        ),
      ],
    ),
    quizFor(
      MyAssignment(
        id: 'assignment-cadastro',
        taskId: 'task-2',
        taskName: 'Cadastro de clientes',
        businessName: 'Mercado Bom Preço',
        taskStatus: TaskStatus.inTraining,
        status: AssignmentStatus.inProgress,
        attempts: 1,
        bestScore: 50,
        assignedAt: today.subtract(const Duration(days: 3)),
      ),
      [
        (
          'Qual campo é obrigatório no cadastro?',
          ['CNPJ', 'Apelido', 'Cor preferida'],
        ),
        (
          'Como corrigir um cadastro salvo?',
          ['Editar o cadastro', 'Criar outro igual', 'Pedir ao cliente'],
        ),
      ],
    ),
    quizFor(
      MyAssignment(
        id: 'assignment-relatorios',
        taskId: 'task-3',
        taskName: 'Relatórios gerenciais',
        businessName: 'Distribuidora Norte',
        taskStatus: TaskStatus.trained,
        status: AssignmentStatus.completed,
        attempts: 2,
        bestScore: 100,
        assignedAt: today.subtract(const Duration(days: 10)),
        completedAt: today.subtract(const Duration(days: 8)),
      ),
      [
        (
          'Onde se exporta um relatório?',
          ['No botão Exportar', 'No Perfil', 'Não é possível'],
        ),
      ],
    ),
    MockAssignment(
      assignment: MyAssignment(
        id: 'assignment-boas-vindas',
        taskId: 'task-4',
        taskName: 'Boas-vindas à plataforma',
        businessName: 'Mercado Bom Preço',
        taskStatus: TaskStatus.scheduled,
        status: AssignmentStatus.pending,
        assignedAt: today,
      ),
    ),
    quizFor(
      MyAssignment(
        id: 'assignment-video',
        taskId: 'task-5',
        taskName: 'Treinamento em vídeo',
        businessName: 'Mercado Bom Preço',
        taskStatus: TaskStatus.pending,
        status: AssignmentStatus.pending,
        assignedAt: today.subtract(const Duration(days: 2)),
      ),
      [
        (
          'Quando o vídeo do treinamento aparece?',
          ['Antes do questionário', 'Só depois de aprovado', 'Nunca'],
        ),
        (
          'Dá para rever o vídeo durante o questionário?',
          ['Sim, pelo botão Rever vídeo', 'Não', 'Só pelo site do YouTube'],
        ),
      ],
      // Big Buck Bunny (Blender Foundation, CC BY), which allows embedding
      videoUrl: mockQuizVideoUrl,
    ),
  ];
}

/// The video of the seeded `assignment-video`.
const String mockQuizVideoUrl = 'https://www.youtube.com/watch?v=aqz-KE-bpKQ';
