import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error_message.dart';
import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../view_model/task_board_view_model.dart';
import '../view_model/task_list_view_model.dart';
import 'board_task_card.dart';
import 'cancelled_button.dart';
import 'task_action_bar.dart';
import 'task_filter_sheet.dart';
import 'tasks_page.dart';

/// Tarefas canceladas: só o filtro no topo, cards vermelhos e o botão
/// Canceladas ativo, que volta para o Kanban.
class CancelledTasksScreen extends ConsumerWidget {
  const CancelledTasksScreen({super.key});

  // Largura do botão Filtrar sozinho no Figma
  static const double _filterButtonWidth = 120;

  static const _board = TaskBoard.cancelled;

  Future<void> _openFilters(BuildContext context, WidgetRef ref) async {
    final viewModel = ref.read(taskBoardProvider(_board).notifier);
    final filters = await showTaskFilterSheet(
      context,
      current: ref.read(taskBoardProvider(_board)).filters,
    );
    if (filters != null) viewModel.applyFilters(filters);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(cancelledTasksProvider);
    final filtering = ref.watch(
      taskBoardProvider(_board).select((s) => s.filters.isActive),
    );

    return TasksPage(
      title: 'Tarefas Canceladas',
      onRefresh: () => ref.read(taskListProvider.notifier).refresh(),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: SizedBox(
              width: _filterButtonWidth,
              child: TaskPillButton(
                icon: TaskIcons.filter,
                label: 'Filtrar',
                onTap: () => _openFilters(context, ref),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        ...tasks.when(
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (error, _) => [
            BoardMessage(
              message: errorMessageFor(error),
              actionLabel: 'Tentar novamente',
              onAction: () => ref.read(taskListProvider.notifier).refresh(),
            ),
          ],
          data: (cancelled) => [
            if (cancelled.isEmpty)
              BoardMessage(
                message: filtering
                    ? 'Nenhuma tarefa cancelada passa nos filtros.'
                    : 'Nenhuma tarefa cancelada.',
              ),
            for (final task in cancelled) ...[
              BoardTaskCard(
                board: _board,
                task: task,
                firstTaskId: cancelled.first.id,
                headerColor: TaskColors.cancelledHeader,
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),

        const SizedBox(height: 16),
        Center(
          child: CancelledButton(
            isActive: true,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
