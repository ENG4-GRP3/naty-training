import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../view_model/cancelled_tasks_view_model.dart';
import 'cancelled_button.dart';
import 'task_action_bar.dart';
import 'task_card.dart';
import 'tasks_page.dart';

/// Tarefas canceladas: só o filtro no topo, cards vermelhos e o botão
/// Canceladas ativo, que volta para o Kanban.
class CancelledTasksScreen extends ConsumerWidget {
  const CancelledTasksScreen({super.key});

  // Largura do botão Filtrar sozinho no Figma
  static const double _filterButtonWidth = 120;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(cancelledTasksViewModelProvider);
    final viewModel = ref.read(cancelledTasksViewModelProvider.notifier);

    return TasksPage(
      title: 'Tarefas Canceladas',
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: SizedBox(
              width: _filterButtonWidth,
              child: TaskPillButton(icon: TaskIcons.filter, label: 'Filtrar'),
            ),
          ),
        ),
        const SizedBox(height: 16),

        for (int index = 0; index < tasks.length; index++) ...[
          TaskCard(
            task: tasks[index],
            headerColor: TaskColors.cancelledHeader,
            onToggleExpand: () => viewModel.toggleExpand(index),
            onToggleStep: (stepIndex) => viewModel.toggleStep(index, stepIndex),
            onToggleShowAllSteps: () => viewModel.toggleShowAllSteps(index),
          ),
          const SizedBox(height: 12),
        ],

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
