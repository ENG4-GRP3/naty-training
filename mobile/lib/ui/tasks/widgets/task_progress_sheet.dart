import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/assignment.dart';
import '../../../domain/models/task.dart';
import '../../core/error_message.dart';
import '../../core/themes/app_theme.dart';
import '../../core/themes/task_colors.dart';
import '../view_model/task_progress_view_model.dart';
import 'task_card.dart';

/// Who [task] reaches and how far each of them has got with its quiz.
Future<void> showTaskProgress(BuildContext context, Task task) {
  final theme = AppTheme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => Theme(
      data: theme,
      child: TaskProgressSheet(task: task),
    ),
  );
}

class TaskProgressSheet extends ConsumerWidget {
  const TaskProgressSheet({required this.task, super.key});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(taskProgressProvider(task.id));
    final text = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          Text(
            'Progresso',
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            [
              task.name,
              if (task.assignee case final assignee?) assignee.label,
            ].join(' · '),
            style: text.bodyMedium?.copyWith(
              color: TaskColors.of(context).textMuted,
            ),
          ),
          if (!task.hasQuiz) ...[
            const SizedBox(height: 12),
            Text(
              'Esta tarefa não tem questionário, então ninguém a conclui '
              'sozinho: ela avança pelo quadro.',
              style: text.bodySmall?.copyWith(
                color: TaskColors.of(context).textMuted,
              ),
            ),
          ],
          const SizedBox(height: 16),
          ...progress.when(
            loading: () => const [
              Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (error, _) => [
              Text(errorMessageFor(error)),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () =>
                      ref.invalidate(taskProgressProvider(task.id)),
                  child: const Text('Tentar novamente'),
                ),
              ),
            ],
            data: (rows) => rows.isEmpty
                ? [
                    Text(
                      'Ninguém recebeu esta tarefa ainda. Numa fila sem '
                      'membros, ela chega a quem entrar nela.',
                      style: text.bodyMedium,
                    ),
                  ]
                : [
                    for (final row in rows)
                      _ProgressRow(row: row, hasQuiz: task.hasQuiz),
                  ],
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.row, required this.hasQuiz});

  final AssigneeProgress row;
  final bool hasQuiz;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final details = [
      if (row.queueName case final queue?)
        'Fila $queue'
      else
        'Atribuição direta',
      if (hasQuiz)
        row.attempts == 0
            ? 'Nenhuma tentativa'
            : '${row.attempts} ${row.attempts == 1 ? 'tentativa' : 'tentativas'}',
      if (row.bestScore case final score?) 'melhor nota $score%',
      if (row.completedAt case final date?)
        'aprovado em ${formatTaskDate(date)}',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: TaskColors.of(context).background,
            child: Text(
              row.personName.isEmpty ? '?' : row.personName[0].toUpperCase(),
              style: const TextStyle(color: TaskColors.purpleHeader),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.personName, style: text.bodyLarge),
                Text(
                  details,
                  style: text.bodySmall?.copyWith(
                    color: TaskColors.of(context).textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AssignmentStatusChip(status: row.status),
        ],
      ),
    );
  }
}

/// Pendente / Em andamento / Aprovado, as a small coloured label.
class AssignmentStatusChip extends StatelessWidget {
  const AssignmentStatusChip({required this.status, super.key});

  final AssignmentStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground) = switch (status) {
      AssignmentStatus.pending => (
        'Pendente',
        const Color(0xFFFEF3C7),
        const Color(0xFF92400E),
      ),
      AssignmentStatus.inProgress => (
        'Em andamento',
        const Color(0xFFE0E7FF),
        const Color(0xFF3730A3),
      ),
      AssignmentStatus.completed => (
        'Aprovado',
        const Color(0xFFD1FAE5),
        const Color(0xFF065F46),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
