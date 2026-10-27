import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/user_role.dart';
import '../../../routing/routes.dart';
import '../../core/error_message.dart';
import '../view_model/task_board_view_model.dart';
import '../view_model/task_list_view_model.dart';
import 'board_task_card.dart';
import 'cancelled_button.dart';
import 'status_ribbon.dart';
import 'task_action_bar.dart';
import 'task_filter_sheet.dart';
import 'task_form_sheet.dart';
import 'tasks_page.dart';

/// Tela principal de Tarefas / Quadro Kanban.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  static const routeName = '/tasks';

  static const _board = TaskBoard.kanban;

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
    final sections = ref.watch(kanbanSectionsProvider);
    final filters = ref.watch(
      taskBoardProvider(_board).select((s) => s.filters),
    );
    final canAdd = ref.watch(currentRoleProvider) != UserRole.user;

    return TasksPage(
      title: 'Tarefas',
      onRefresh: () => ref.read(taskListProvider.notifier).refresh(),
      children: [
        // Barra de ações (Filtrar | Adicionar | Config)
        TaskActionBar(
          onFilterTap: () => _openFilters(context, ref),
          onAddTap: canAdd ? () => showTaskForm(context) : null,
        ),
        if (filters.isActive)
          BoardMessage(
            message: 'Mostrando só as tarefas que passam nos filtros.',
            actionLabel: 'Limpar filtros',
            onAction: () => ref
                .read(taskBoardProvider(_board).notifier)
                .applyFilters(const TaskFilters()),
          ),
        const SizedBox(height: 16),

        ...sections.when(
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
          data: _buildSections,
        ),

        // Espaço antes do botão de canceladas
        const SizedBox(height: 16),

        // Botão centralizado de Canceladas
        Center(
          child: CancelledButton(
            onTap: () => Navigator.of(context).pushNamed(Routes.cancelledTasks),
          ),
        ),

        // Espaço final na rolagem
        const SizedBox(height: 24),
      ],
    );
  }

  List<Widget> _buildSections(List<KanbanSection> sections) {
    final firstTaskId = sections
        .expand((section) => section.tasks)
        .firstOrNull
        ?.id;

    return [
      for (final section in sections) ...[
        // Faixa verde / Chevron de Status
        StatusRibbon(title: section.title),
        const SizedBox(height: 8),

        // Cards pertencentes à seção
        if (section.tasks.isEmpty)
          const BoardMessage(message: 'Nenhuma tarefa nesta etapa.'),
        for (final task in section.tasks) ...[
          BoardTaskCard(board: _board, task: task, firstTaskId: firstTaskId),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),
      ],
    ];
  }
}
