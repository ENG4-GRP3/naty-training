import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../routing/routes.dart';
import '../view_model/tasks_view_model.dart';
import 'cancelled_button.dart';
import 'status_ribbon.dart';
import 'task_action_bar.dart';
import 'task_card.dart';
import 'tasks_page.dart';

/// Tela principal de Tarefas / Quadro Kanban.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  static const routeName = '/tasks';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tasksViewModelProvider);
    final viewModel = ref.read(tasksViewModelProvider.notifier);

    return TasksPage(
      title: 'Tarefas',
      children: [
        // Barra de ações (Filtrar | Adicionar | Config)
        const TaskActionBar(),
        const SizedBox(height: 16),

        // Lista de seções de status e seus cards
        for (int sIndex = 0; sIndex < state.sections.length; sIndex++) ...[
          // Faixa verde / Chevron de Status
          StatusRibbon(title: state.sections[sIndex].title),
          const SizedBox(height: 8),

          // Cards pertencentes à seção
          for (
            int tIndex = 0;
            tIndex < state.sections[sIndex].tasks.length;
            tIndex++
          ) ...[
            TaskCard(
              task: state.sections[sIndex].tasks[tIndex],
              onToggleExpand: () => viewModel.toggleExpand(sIndex, tIndex),
              onToggleStep: (stepIndex) =>
                  viewModel.toggleStep(sIndex, tIndex, stepIndex),
              onToggleShowAllSteps: () =>
                  viewModel.toggleShowAllSteps(sIndex, tIndex),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
        ],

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
}
