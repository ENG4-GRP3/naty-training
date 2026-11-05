import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/lookups.dart';
import '../../../domain/models/task.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/app_theme.dart';
import '../../core/themes/task_colors.dart';
import '../view_model/lookups_view_model.dart';
import '../view_model/task_list_view_model.dart';
import 'task_actions.dart';
import 'task_card.dart';

/// Opens the task form: empty for a new task, filled when [editing].
///
/// Always on the light palette of the Tarefas screens, even when opened from
/// the dark Dashboard.
Future<void> showTaskForm(BuildContext context, {Task? editing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.light.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => Theme(
      data: AppTheme.light,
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

  String? _error;
  bool _saving = false;

  bool get _isEditing => widget.editing != null;

  @override
  void dispose() {
    _name.dispose();
    _responsible.dispose();
    for (final step in _steps) {
      step.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save(List<Business> businesses) async {
    // Same checks, same order, as the web task form
    final name = _name.text.trim();
    final String? problem;
    if (name.isEmpty) {
      problem = 'Informe o nome da tarefa.';
    } else if (_businessId == null) {
      problem = 'Selecione uma empresa para a tarefa.';
    } else if (_queues.isEmpty) {
      problem = 'Selecione pelo menos uma fila.';
    } else {
      problem = null;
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
    final text = Theme.of(context).textTheme;

    return Padding(
      // Keeps the focused field above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? 'Editar tarefa' : 'Nova tarefa',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _name,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nome da tarefa'),
            ),
            const SizedBox(height: 16),
            businesses.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => _LookupError(
                message: 'Não foi possível carregar as empresas.',
                onRetry: () => ref.invalidate(businessesProvider),
              ),
              data: (list) => DropdownButtonFormField<String>(
                initialValue: list.any((b) => b.id == _businessId)
                    ? _businessId
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Empresa'),
                items: [
                  for (final business in list)
                    DropdownMenuItem(
                      value: business.id,
                      child: Text(business.name),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _businessId = value),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _responsible,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Responsável'),
            ),
            const SizedBox(height: 20),
            Text('Filas', style: text.titleSmall),
            const SizedBox(height: 8),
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
            const SizedBox(height: 20),
            Text('Etapas', style: text.titleSmall),
            const SizedBox(height: 4),
            for (final step in _steps) _buildStepRow(step),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _saving
                    ? null
                    : () => setState(() => _steps.add(_StepField(''))),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Adicionar etapa'),
              ),
            ),
            const SizedBox(height: 12),
            _buildSchedule(),
            if (_error case final error?) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving
                  ? null
                  : () => _save(businesses.value ?? const []),
              style: FilledButton.styleFrom(
                backgroundColor: TaskColors.purpleHeader,
                minimumSize: const Size.fromHeight(48),
              ),
              child: _saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEditing ? 'Salvar alterações' : 'Criar tarefa'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueues(Set<String> names) {
    final sorted = names.toList()..sort();
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final name in sorted)
          FilterChip(
            label: Text(name),
            selected: _queues.contains(name),
            selectedColor: TaskColors.queue(name).withAlpha(60),
            onSelected: _saving
                ? null
                : (selected) => setState(() {
                    selected ? _queues.add(name) : _queues.remove(name);
                  }),
          ),
      ],
    );
  }

  Widget _buildStepRow(_StepField step) {
    return Row(
      children: [
        Checkbox(
          value: step.done,
          onChanged: _saving
              ? null
              : (value) => setState(() => step.done = value ?? false),
        ),
        Expanded(
          child: TextField(
            controller: step.controller,
            enabled: !_saving,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Ex.: Ensinar a cadastrar',
              isDense: true,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Remover etapa',
          onPressed: _saving
              ? null
              : () => setState(() {
                  _steps.remove(step);
                  step.controller.dispose();
                }),
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }

  Widget _buildSchedule() {
    final date = _scheduledFor;
    return Row(
      children: [
        const Icon(Icons.event_rounded, color: TaskColors.textMuted),
        const SizedBox(width: 12),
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
            onPressed: _saving
                ? null
                : () => setState(() => _scheduledFor = null),
            icon: const Icon(Icons.close_rounded),
          ),
        TextButton(
          onPressed: _saving
              ? null
              : () async {
                  final picked = await pickTrainingDate(context, initial: date);
                  if (picked != null) setState(() => _scheduledFor = picked);
                },
          child: Text(date == null ? 'Agendar' : 'Alterar'),
        ),
      ],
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
