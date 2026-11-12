import '../../../domain/models/app_exception.dart';
import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../domain/models/task.dart';
import '../../../utils/result.dart';
import '../lookup/lookup_repository.dart';
import 'task_repository.dart';

/// In-memory [TaskRepository] for `USE_MOCKS=true` and for widget tests.
///
/// Writes are kept for the life of the instance, so the board behaves like
/// the real one: a step ticked on Tarefas shows on the Dashboard. Assigning a
/// task reaches the [mockPeople] of the chosen queue, as the server would.
class TaskRepositoryMock implements TaskRepository {
  TaskRepositoryMock({
    this.latency = const Duration(milliseconds: 600),
    List<Task>? seed,
  }) : _tasks = [...(seed ?? seedTasks())];

  final Duration latency;
  final List<Task> _tasks;
  int _nextId = 1;

  final Map<String, QuizDraft> _quizzes = {};
  final Map<String, List<AssigneeProgress>> _progress = {};

  @override
  Future<Result<List<Task>>> getTasks() async {
    await Future<void>.delayed(latency);
    return Result.ok(List.unmodifiable(_tasks));
  }

  @override
  Future<Result<Task>> create(TaskDraft draft) async {
    await Future<void>.delayed(latency);
    final id = 'mock-${_nextId++}';
    final quiz = draft.quiz;
    if (quiz != null && !quiz.isEmpty) _quizzes[id] = quiz;
    _progress[id] = _reached(id, draft.assignee);

    final task = _withProgress(
      Task(
        id: id,
        name: draft.name,
        status: draft.statusFor(),
        businessId: draft.businessId,
        businessName: draft.businessName,
        responsible: draft.responsible,
        queues: draft.queues,
        steps: draft.steps,
        createdAt: DateTime.now(),
        completeAt: draft.scheduledFor,
        assignee: draft.assignee,
      ),
    );
    _tasks.add(task);
    return Result.ok(task);
  }

  @override
  Future<Result<Task>> update(Task task) async {
    await Future<void>.delayed(latency);
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) return const Result.error(_notFound);
    _tasks[index] = task;
    return Result.ok(task);
  }

  @override
  Future<Result<Task>> setStatus(
    Task task,
    TaskStatus status, {
    DateTime? completeAt,
  }) => update(
    task.copyWith(status: status, completeAt: completeAt ?? task.completeAt),
  );

  @override
  Future<Result<Task>> toggleStep(Task task, int index) =>
      update(task.withStepToggled(index));

  @override
  Future<Result<void>> delete(String id) async {
    await Future<void>.delayed(latency);
    final before = _tasks.length;
    _tasks.removeWhere((t) => t.id == id);
    if (_tasks.length == before) return const Result.error(_notFound);
    _quizzes.remove(id);
    _progress.remove(id);
    return const Result.ok(null);
  }

  @override
  Future<Result<AuthoredQuiz>> getQuiz(String taskId) async {
    await Future<void>.delayed(latency);
    return Result.ok(
      AuthoredQuiz(
        quiz: _quizzes[taskId] ?? const QuizDraft(),
        locked: _isLocked(taskId),
      ),
    );
  }

  @override
  Future<Result<Task>> saveQuiz(Task task, QuizDraft quiz) async {
    await Future<void>.delayed(latency);
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) return const Result.error(_notFound);
    if (_isLocked(task.id)) return const Result.error(_locked);
    quiz.isEmpty ? _quizzes.remove(task.id) : _quizzes[task.id] = quiz;
    return Result.ok(_tasks[index] = _withProgress(_tasks[index]));
  }

  @override
  Future<Result<Task>> assign(String taskId, TaskAssignee? assignee) async {
    await Future<void>.delayed(latency);
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return const Result.error(_notFound);
    // Whoever already passed stays, as on the server
    final passed = [
      for (final row in _progress[taskId] ?? const <AssigneeProgress>[])
        if (row.status == AssignmentStatus.completed) row,
    ];
    _progress[taskId] = [
      ...passed,
      for (final row in _reached(taskId, assignee))
        if (!passed.any((p) => p.personId == row.personId)) row,
    ];
    final task = _tasks[index].copyWith(assignee: assignee);
    return Result.ok(_tasks[index] = _withProgress(task));
  }

  @override
  Future<Result<List<AssigneeProgress>>> getProgress(String taskId) async {
    await Future<void>.delayed(latency);
    return Result.ok(List.unmodifiable(_progress[taskId] ?? const []));
  }

  bool _isLocked(String taskId) =>
      (_progress[taskId] ?? const []).any((row) => row.attempts > 0);

  /// One pending row per person [assignee] reaches.
  List<AssigneeProgress> _reached(String taskId, TaskAssignee? assignee) {
    if (assignee == null) return [];
    final people = switch (assignee.type) {
      AssigneeType.user => [
        for (final p in mockPeople)
          if (p.id == assignee.id) p,
      ],
      AssigneeType.queue => mockQueueMembers(assignee.id),
    };
    return [
      for (final person in people)
        AssigneeProgress(
          assignmentId: '$taskId-${person.id}',
          personId: person.id,
          personName: person.name,
          queueName: assignee.type == AssigneeType.queue ? assignee.name : null,
          status: AssignmentStatus.pending,
        ),
    ];
  }

  Task _withProgress(Task task) {
    final rows = _progress[task.id] ?? const <AssigneeProgress>[];
    return task.copyWith(
      quizQuestionCount: _quizzes[task.id]?.questions.length ?? 0,
      progress: TaskProgress(
        assigned: rows.length,
        completed: rows
            .where((r) => r.status == AssignmentStatus.completed)
            .length,
        inProgress: rows
            .where((r) => r.status == AssignmentStatus.inProgress)
            .length,
      ),
    );
  }

  static const _notFound = _MockNotFound();

  static const _locked = ApiException(
    'Este questionário já foi respondido e não pode mais ser alterado.',
    statusCode: 409,
  );
}

class _MockNotFound implements Exception {
  const _MockNotFound();

  @override
  String toString() => 'Tarefa não encontrada.';
}

/// The prototype's board: four Kanban columns plus the cancelled tasks, with
/// dates relative to today so they read as real deadlines.
List<Task> seedTasks() {
  final today = DateTime.now();
  DateTime inDays(int days) =>
      DateTime(today.year, today.month, today.day + days);

  List<TaskStep> steps(List<String> names, {int done = 0}) => [
    for (var i = 0; i < names.length; i++)
      TaskStep(name: names[i], done: i < done),
  ];

  const allQueues = ['Suporte', 'Administrador', 'Master', 'Analista'];

  Task task(
    int id,
    String name,
    TaskStatus status,
    String business,
    String responsible,
    List<String> queues,
    List<TaskStep> taskSteps,
    int dueInDays,
  ) => Task(
    id: 'task-$id',
    name: name,
    status: status,
    businessId: 'business-${business.toLowerCase().replaceAll(' ', '-')}',
    businessName: business,
    responsible: responsible,
    queues: queues,
    steps: taskSteps,
    createdAt: inDays(-30 + id),
    completeAt: inDays(dueInDays),
  );

  return [
    task(
      1,
      'Gestão de tarefas',
      TaskStatus.pending,
      'Business',
      'Carlos',
      allQueues,
      steps([
        'Ensinar a adicionar',
        'Ensinar a editar',
        'Ensinar a remover',
        'Ensinar a filtrar',
        'Ensinar a exportar relatório',
      ]),
      2,
    ),
    task(
      2,
      'Cadastro de empresas',
      TaskStatus.pending,
      'Alfa Logística',
      'Marina',
      ['Administrador', 'Master'],
      steps(['Cadastrar empresa matriz', 'Cadastrar filiais']),
      4,
    ),
    task(
      3,
      'Configurar departamentos',
      TaskStatus.pending,
      'Grupo Vale',
      'Natália',
      ['Administrador'],
      steps([
        'Criar departamentos',
        'Definir supervisores',
        'Vincular usuários',
        'Revisar permissões',
      ]),
      7,
    ),
    task(
      4,
      'Treinamento do suporte',
      TaskStatus.scheduled,
      'Sul Motores',
      'Rafael',
      ['Suporte'],
      steps(['Abrir chamado', 'Responder chamado', 'Encerrar chamado']),
      9,
    ),
    task(
      5,
      'Treinamento de analistas',
      TaskStatus.scheduled,
      'Loja Central',
      'Natália',
      ['Analista', 'Master'],
      steps(['Ler painel de indicadores', 'Gerar relatório mensal']),
      12,
    ),
    task(
      6,
      'Uso do Kanban',
      TaskStatus.inTraining,
      'Distribuidora Norte',
      'Carlos',
      ['Suporte', 'Analista'],
      steps([
        'Mover cards',
        'Comentar em tarefas',
        'Ver histórico',
        'Anexar arquivos',
      ], done: 2),
      1,
    ),
    task(
      7,
      'Gestão de usuários',
      TaskStatus.inTraining,
      'Contábil Pro',
      'Marina',
      ['Administrador'],
      steps([
        'Convidar usuário',
        'Alterar perfil',
        'Desativar usuário',
      ], done: 1),
      3,
    ),
    task(
      8,
      'Acesso ao sistema',
      TaskStatus.trained,
      'Business',
      'Natália',
      allQueues,
      steps(['Primeiro login', 'Redefinir senha', 'Editar perfil'], done: 3),
      0,
    ),
    task(
      9,
      'Navegação básica',
      TaskStatus.trained,
      'Grupo Vale',
      'Rafael',
      ['Analista'],
      steps(['Usar o menu lateral', 'Buscar tarefas'], done: 2),
      1,
    ),
    task(
      10,
      'Integração com o ERP',
      TaskStatus.cancelled,
      'Sul Motores',
      'Carlos',
      allQueues,
      steps([
        'Mapear campos do ERP',
        'Configurar sincronização',
        'Validar importação',
        'Treinar equipe financeira',
      ]),
      5,
    ),
    task(
      11,
      'Relatórios personalizados',
      TaskStatus.cancelled,
      'Loja Central',
      'Natália',
      ['Analista'],
      steps(['Criar modelo de relatório', 'Agendar envio por e-mail']),
      8,
    ),
    task(
      12,
      'Aplicativo do cliente',
      TaskStatus.cancelled,
      'Alfa Logística',
      'Marina',
      ['Suporte', 'Master'],
      steps(['Instalar o app', 'Liberar acessos', 'Apresentar notificações']),
      11,
    ),
    task(
      13,
      'Migração de dados antigos',
      TaskStatus.cancelled,
      'Contábil Pro',
      'Rafael',
      ['Administrador'],
      steps(['Exportar base antiga', 'Conferir duplicados']),
      15,
    ),
  ];
}
