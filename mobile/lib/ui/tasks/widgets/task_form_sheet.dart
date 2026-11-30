import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../domain/models/assignment.dart';
import '../../../domain/models/lookups.dart';
import '../../../domain/models/quiz.dart';
import '../../../domain/models/task.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/app_theme.dart';
import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../view_model/lookups_view_model.dart';
import '../view_model/task_list_view_model.dart';
import '../view_model/task_progress_view_model.dart';
import 'quiz_editor.dart';
import 'task_actions.dart';
import 'task_card.dart';
import 'task_form_parts.dart';

/// Opens the task form: empty for a new task, filled when [editing].
///
/// On the app's light or dark theme, not the Dashboard's, even when opened
/// from there.
Future<void> showTaskForm(BuildContext context, {Task? editing}) {
  final theme = AppTheme.of(context);
  return showTaskFormSheet<void>(
    context,
    builder: (_) => Theme(
      data: theme,
      child: TaskFormSheet(editing: editing),
    ),
  );
}

class TaskFormSheet extends ConsumerStatefulWidget {
  const TaskFormSheet({this.editing, super.key});

  final Task? editing;

  @override
  ConsumerState<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _StepField {
  _StepField(String name, {this.done = false})
    : controller = TextEditingController(text: name);

  final TextEditingController controller;
  bool done;
}

/// Who the form assigns the task to.
enum _AssignMode { none, user, queue }

class _TaskFormSheetState extends ConsumerState<TaskFormSheet> {
  late final _name = TextEditingController(text: widget.editing?.name);
  late final _responsible = TextEditingController(
    text: widget.editing?.responsible,
  );
  late String? _businessId = widget.editing?.businessId;
  late final Set<String> _queues = {...?widget.editing?.queues};
  late final List<_StepField> _steps = [
    for (final step in widget.editing?.steps ?? const <TaskStep>[])
      _StepField(step.name, done: step.done),
  ];
  late DateTime? _scheduledFor = widget.editing?.completeAt;

  late _AssignMode _assignMode = switch (widget.editing?.assignee?.type) {
    null => _AssignMode.none,
    AssigneeType.user => _AssignMode.user,
    AssigneeType.queue => _AssignMode.queue,
  };
  late String? _personId = widget.editing?.assignee?.type == AssigneeType.user
      ? widget.editing?.assignee?.id
      : null;
  late String? _queueId = widget.editing?.assignee?.type == AssigneeType.queue
      ? widget.editing?.assignee?.id
      : null;

  final List<QuizQuestionField> _questions = [];

  /// "Adicionar Vídeo" and its link, part of the quiz.
  final QuizVideoField _video = QuizVideoField();

  /// Whether the quiz on screen is the one to save. A new task's always is;
  /// an edited task's only once its saved quiz has loaded.
  late bool _quizReady = !_editsSavedQuiz;

  /// Whether the user changed the quiz; an edit only sends it then.
  bool _quizTouched = false;

  /// Someone already answered the saved quiz, so it can't change.
  QuizDraft? _lockedQuiz;

  String? _error;
  bool _saving = false;

  bool get _isEditing => widget.editing != null;

  bool get _editsSavedQuiz => widget.editing?.hasQuiz ?? false;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null && editing.hasQuiz) {
      // Fill the editor once with the saved quiz
      ref.listenManual(taskQuizProvider(editing.id), (_, next) {
        if (_quizReady || !mounted) return;
        if (next case AsyncData(:final value)) {
          setState(() {
            _quizReady = true;
            if (value.locked) {
              _lockedQuiz = value.quiz;
            } else {
              _questions.addAll(
                value.quiz.questions.map(QuizQuestionField.fromDraft),
              );
              _video.load(value.quiz.videoUrl);
            }
          });
        }
      }, fireImmediately: true);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _responsible.dispose();
    for (final step in _steps) {
      step.controller.dispose();
    }
    for (final question in _questions) {
      question.dispose();
    }
    _video.dispose();
    super.dispose();
  }

  /// The assignee the form describes, named from the lookups.
  TaskAssignee? _assignee(List<Person> people, List<Department> queues) {
    switch (_assignMode) {
      case _AssignMode.none:
        return null;
      case _AssignMode.user:
        final id = _personId!;
        final name = people.where((p) => p.id == id).firstOrNull?.name;
        return TaskAssignee(
          type: AssigneeType.user,
          id: id,
          name: name ?? widget.editing?.assignee?.name ?? '',
        );
      case _AssignMode.queue:
        final id = _queueId!;
        final name = queues.where((q) => q.id == id).firstOrNull?.name;
        return TaskAssignee(
          type: AssigneeType.queue,
          id: id,
          name: name ?? widget.editing?.assignee?.name ?? '',
        );
    }
  }

  QuizDraft get _quizDraft => QuizDraft(
    questions: [for (final q in _questions) q.toDraft()],
    videoUrl: _video.toDraft(),
  );

  /// What to send as the quiz: on a new task, whatever was written (a ticked
  /// video alone too, so its problem shows instead of it being dropped); on
  /// an edit, only a change, and never over a locked quiz.
  QuizDraft? get _quizToSave {
    if (!_isEditing) {
      return _questions.isEmpty && !_video.enabled ? null : _quizDraft;
    }
    if (_lockedQuiz != null || !_quizTouched) return null;
    return _quizDraft;
  }

  Future<void> _save(
    List<Business> businesses,
    List<Person> people,
    List<Department> departments,
  ) async {
    // Same checks, same order, as the web task form
    final name = _name.text.trim();
    final String? problem;
    if (name.isEmpty) {
      problem = 'Informe o nome da tarefa.';
    } else if (_businessId == null) {
      problem = 'Selecione uma empresa para a tarefa.';
    } else if (_queues.isEmpty) {
      problem = 'Selecione pelo menos uma fila.';
    } else if (_assignMode == _AssignMode.user && _personId == null) {
      problem = 'Selecione o usuário que vai receber a tarefa.';
    } else if (_assignMode == _AssignMode.queue && _queueId == null) {
      problem = 'Selecione a fila que vai receber a tarefa.';
    } else if (!_quizReady) {
      problem = 'Aguarde o questionário carregar.';
    } else {
      problem = _quizToSave?.problem;
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    final business = businesses.where((b) => b.id == _businessId).firstOrNull;
    final draft = TaskDraft(
      name: name,
      businessId: _businessId!,
      businessName: business?.name ?? widget.editing?.businessName ?? '',
      responsible: _responsible.text.trim(),
      queues: _queues.toList(),
      steps: [
        for (final step in _steps)
          if (step.controller.text.trim().isNotEmpty)
            TaskStep(name: step.controller.text.trim(), done: step.done),
      ],
      scheduledFor: _scheduledFor,
      assignee: _assignee(people, departments),
      quiz: _quizToSave,
    );

    setState(() {
      _saving = true;
      _error = null;
    });
    final tasks = ref.read(taskListProvider.notifier);
    final editing = widget.editing;
    final result = editing == null
        ? await tasks.create(draft)
        : await tasks.edit(editing.id, draft);
    if (!mounted) return;

    switch (result) {
      case Ok():
        Navigator.of(context).pop();
      case Error(:final error):
        setState(() {
          _saving = false;
          _error = errorMessageFor(error);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final businesses = ref.watch(businessesProvider);
    final departments = ref.watch(departmentsProvider);
    final people = ref.watch(peopleProvider);

    return TaskFormFrame(
      title: _isEditing ? 'Editar tarefa' : 'Tarefas',
      onSave: _saving
          ? null
          : () => _save(
              businesses.value ?? const [],
              people.value ?? const [],
              departments.value ?? const [],
            ),
      child: TaskFormCard(
        titleController: _name,
        titleHint: 'Nome da tarefa',
        enabled: !_saving,
        children: [
          if (_error case final error?) TaskFormError(error),
          const TaskFormLabel('Responsável'),
          TaskFormField(
            controller: _responsible,
            hint: 'Quem vai treinar',
            textCapitalization: TextCapitalization.words,
            enabled: !_saving,
          ),
          const TaskFormLabel('Empresa'),
          businesses.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _LookupError(
              message: 'Não foi possível carregar as empresas.',
              onRetry: () => ref.invalidate(businessesProvider),
            ),
            data: _buildBusiness,
          ),
          const TaskFormLabel('Atribuir a'),
          _buildAssignment(people, departments),
          const TaskFormLabel('Etapas'),
          TaskFormListBox(
            emptyText: 'Nenhuma etapa.',
            children: [for (final step in _steps) _buildStepRow(step)],
          ),
          const SizedBox(height: 16),
          Center(
            child: TaskFormAddButton(
              onTap: _saving
                  ? null
                  : () => setState(() => _steps.add(_StepField(''))),
            ),
          ),
          const TaskFormLabel('Questionário'),
          _buildQuiz(),
          const TaskFormLabel('Agendamento'),
          _buildSchedule(),
          const SizedBox(height: 28),
          const TaskFormGradientTitle('Filas'),
          const TaskFormLabel('Disponíveis'),
          departments.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _LookupError(
              message: 'Não foi possível carregar as filas.',
              onRetry: () => ref.invalidate(departmentsProvider),
            ),
            data: (list) => _buildQueues({
              for (final department in list) department.name,
              // A queue removed since the task was saved stays selectable
              ..._queues,
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBusiness(List<Business> list) {
    // DropdownButton drops the theme font unless the style starts from it
    final style = Theme.of(context).textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: TaskColors.of(context).formText,
    );
    return TaskFormBox(
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: list.any((b) => b.id == _businessId) ? _businessId : null,
          isExpanded: true,
          isDense: true,
          focusColor: Colors.transparent,
          dropdownColor: TaskColors.of(context).cardBackground,
          borderRadius: BorderRadius.circular(14),
          hint: Text(
            'Empresa atendida',
            style: style.copyWith(color: TaskColors.of(context).formHint),
          ),
          style: style,
          items: [
            for (final business in list)
              DropdownMenuItem(value: business.id, child: Text(business.name)),
          ],
          onChanged: _saving
              ? null
              : (value) => setState(() => _businessId = value),
        ),
      ),
    );
  }

  Widget _buildAssignment(
    AsyncValue<List<Person>> people,
    AsyncValue<List<Department>> departments,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_AssignMode>(
          segments: const [
            ButtonSegment(value: _AssignMode.none, label: Text('Ninguém')),
            ButtonSegment(
              value: _AssignMode.user,
              icon: Icon(Icons.person_outline_rounded),
              label: Text('Usuário'),
            ),
            ButtonSegment(
              value: _AssignMode.queue,
              icon: Icon(Icons.groups_outlined),
              label: Text('Fila'),
            ),
          ],
          selected: {_assignMode},
          showSelectedIcon: false,
          onSelectionChanged: _saving
              ? null
              : (selection) => setState(() => _assignMode = selection.first),
        ),
        if (_assignMode == _AssignMode.user) ...[
          const SizedBox(height: 12),
          people.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _LookupError(
              message: 'Não foi possível carregar os usuários.',
              onRetry: () => ref.invalidate(peopleProvider),
            ),
            data: (list) {
              final offered = [
                for (final person in list)
                  // Someone inactive stays listed only if already assigned
                  if (person.active || person.id == _personId) person,
              ];
              return DropdownButtonFormField<String>(
                key: const ValueKey('assign-person'),
                initialValue: offered.any((p) => p.id == _personId)
                    ? _personId
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Usuário'),
                items: [
                  for (final person in offered)
                    DropdownMenuItem(
                      value: person.id,
                      child: Text(person.name),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _personId = value),
              );
            },
          ),
        ],
        if (_assignMode == _AssignMode.queue) ...[
          const SizedBox(height: 12),
          departments.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => _LookupError(
              message: 'Não foi possível carregar as filas.',
              onRetry: () => ref.invalidate(departmentsProvider),
            ),
            data: (list) => DropdownButtonFormField<String>(
              key: const ValueKey('assign-queue'),
              initialValue: list.any((q) => q.id == _queueId) ? _queueId : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Fila',
                helperText: 'Todos da fila recebem a tarefa.',
              ),
              items: [
                for (final queue in list)
                  DropdownMenuItem(value: queue.id, child: Text(queue.name)),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() {
                      _queueId = value;
                      // The queue it goes to is also one it is tagged with
                      final name = list
                          .where((q) => q.id == value)
                          .firstOrNull
                          ?.name;
                      if (name != null) _queues.add(name);
                    }),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuiz() {
    final editing = widget.editing;
    if (!_quizReady && editing != null) {
      final saved = ref.watch(taskQuizProvider(editing.id));
      if (saved case AsyncError()) {
        return _LookupError(
          message: 'Não foi possível carregar o questionário.',
          onRetry: () => ref.invalidate(taskQuizProvider(editing.id)),
        );
      }
      return const LinearProgressIndicator();
    }
    if (_lockedQuiz case final locked?) {
      return LockedQuizSummary(quiz: locked);
    }
    return QuizEditor(
      questions: _questions,
      video: _video,
      enabled: !_saving,
      onChanged: () => setState(() => _quizTouched = true),
    );
  }

  Widget _buildQueues(Set<String> names) {
    final sorted = names.toList()..sort();
    return TaskFormListBox(
      emptyText: 'Nenhuma fila cadastrada.',
      children: [
        for (final name in sorted)
          TaskFormListRow(
            text: name,
            textColor: TaskColors.of(context).queueText(name),
            checked: _queues.contains(name),
            enabled: !_saving,
            onToggle: () => setState(() {
              if (!_queues.remove(name)) _queues.add(name);
            }),
          ),
      ],
    );
  }

  Widget _buildStepRow(_StepField step) {
    return TaskFormListRow(
      key: ObjectKey(step),
      controller: step.controller,
      hint: 'Ex.: Ensinar a cadastrar',
      checked: step.done,
      enabled: !_saving,
      onToggle: () => setState(() => step.done = !step.done),
      onRemove: () => setState(() {
        _steps.remove(step);
        step.controller.dispose();
      }),
    );
  }

  Widget _buildSchedule() {
    final date = _scheduledFor;
    return TaskFormBox(
      onTap: _saving
          ? null
          : () async {
              final picked = await pickTrainingDate(context, initial: date);
              if (picked != null) setState(() => _scheduledFor = picked);
            },
      child: Row(
        children: [
          SvgPicture.asset(TaskIcons.calendar, width: 14, height: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              date == null
                  ? 'Sem data agendada'
                  : 'Agendado para ${formatTaskDate(date)}',
            ),
          ),
          if (date != null)
            IconButton(
              tooltip: 'Remover data',
              visualDensity: VisualDensity.compact,
              onPressed: _saving
                  ? null
                  : () => setState(() => _scheduledFor = null),
              icon: Icon(
                Icons.close_rounded,
                size: 16,
                color: TaskColors.of(context).formHint,
              ),
            ),
        ],
      ),
    );
  }
}

class _LookupError extends StatelessWidget {
  const _LookupError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(message)),
        TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
      ],
    );
  }
}
