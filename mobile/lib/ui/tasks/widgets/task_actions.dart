import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../view_model/task_board_view_model.dart';
import '../view_model/task_list_view_model.dart';
import 'task_form_sheet.dart';

/// Shows why a task change did not stick. The board has already put the
/// task back, so this only has to explain.
void reportTaskFailure(
  ScaffoldMessengerState messenger,
  Result<Object?> result,
) {
  if (result case Error(:final error)) {
    messenger.showSnackBar(SnackBar(content: Text(errorMessageFor(error))));
  }
}

sealed class _Action {
  const _Action();
}

class _Move extends _Action {
  const _Move(this.status);
  final TaskStatus status;
}

class _Schedule extends _Action {
  const _Schedule();
}

class _Cancel extends _Action {
  const _Cancel();
}

class _Reopen extends _Action {
  const _Reopen();
}

class _Edit extends _Action {
  const _Edit();
}

class _Delete extends _Action {
  const _Delete();
}

/// The card's actions sheet: move between columns, schedule, cancel or
/// reopen, edit, delete. Deleting is for supervisors and admins, as on the
/// server.
Future<void> showTaskActions(
  BuildContext context,
  WidgetRef ref,
  Task task,
) async {
  final canDelete = ref.read(currentRoleProvider) != UserRole.user;
  final cancelled = task.status == TaskStatus.cancelled;

  final action = await showModalBottomSheet<_Action>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      void choose(_Action action) => Navigator.pop(sheetContext, action);

      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  task.name,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!cancelled) ...[
                for (final (status, title) in kanbanColumns)
                  if (status != task.status)
                    ListTile(
                      leading: const Icon(Icons.arrow_forward_rounded),
                      title: Text('Mover para $title'),
                      onTap: () => choose(_Move(status)),
                    ),
                ListTile(
                  leading: const Icon(Icons.event_rounded),
                  title: const Text('Agendar treinamento'),
                  onTap: () => choose(const _Schedule()),
                ),
              ],
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Editar'),
                onTap: () => choose(const _Edit()),
              ),
              if (cancelled)
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Reabrir'),
                  onTap: () => choose(const _Reopen()),
                )
              else
                ListTile(
                  leading: const Icon(Icons.block_rounded),
                  title: const Text('Cancelar tarefa'),
                  onTap: () => choose(const _Cancel()),
                ),
              if (canDelete)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                  title: Text(
                    'Excluir',
                    style: TextStyle(
                      color: Theme.of(sheetContext).colorScheme.error,
                    ),
                  ),
                  onTap: () => choose(const _Delete()),
                ),
            ],
          ),
        ),
      );
    },
  );
  if (action == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final tasks = ref.read(taskListProvider.notifier);

  switch (action) {
    case _Move(:final status):
      reportTaskFailure(messenger, await tasks.setStatus(task.id, status));
    case _Schedule():
      final date = await pickTrainingDate(context, initial: task.completeAt);
      if (date == null) return;
      reportTaskFailure(
        messenger,
        await tasks.setStatus(task.id, TaskStatus.scheduled, completeAt: date),
      );
    case _Cancel():
      final confirmed = await _confirm(
        context,
        title: 'Cancelar tarefa?',
        message: 'Ela vai para Canceladas e pode ser reaberta depois.',
        action: 'Cancelar tarefa',
      );
      if (!confirmed) return;
      reportTaskFailure(
        messenger,
        await tasks.setStatus(task.id, TaskStatus.cancelled),
      );
    case _Reopen():
      reportTaskFailure(
        messenger,
        await tasks.setStatus(task.id, TaskStatus.pending),
      );
    case _Edit():
      if (context.mounted) await showTaskForm(context, editing: task);
    case _Delete():
      final confirmed = await _confirm(
        context,
        title: 'Excluir tarefa?',
        message:
            'A tarefa e suas etapas serão apagadas. Isso não pode ser desfeito.',
        action: 'Excluir',
      );
      if (!confirmed) return;
      reportTaskFailure(messenger, await tasks.delete(task.id));
  }
}

/// Date picker for a training, from a year back to three years ahead.
Future<DateTime?> pickTrainingDate(BuildContext context, {DateTime? initial}) {
  final today = DateUtils.dateOnly(DateTime.now());
  final first = DateTime(today.year - 1, today.month, today.day);
  final last = DateTime(today.year + 3, today.month, today.day);
  var start = initial == null ? today : DateUtils.dateOnly(initial);
  if (start.isBefore(first) || start.isAfter(last)) start = today;

  return showDatePicker(
    context: context,
    initialDate: start,
    firstDate: first,
    lastDate: last,
    helpText: 'Data do treinamento',
  );
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  if (!context.mounted) return false;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Voltar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
