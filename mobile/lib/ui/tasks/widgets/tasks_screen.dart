import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../../core/ui/inset_surface.dart';
import '../view_model/tasks_view_model.dart';
import 'cancelled_button.dart';
import 'status_ribbon.dart';
import 'task_action_bar.dart';
import 'task_card.dart';

/// Tela principal de Tarefas / Quadro Kanban.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  static const routeName = '/tasks';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tasksViewModelProvider);
    final viewModel = ref.read(tasksViewModelProvider.notifier);

    return Scaffold(
      backgroundColor: TaskColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Cabeçalho da página: Ícone de lista e título "Tarefas"
            _buildTopTitle(),

            // Conteúdo com rolagem contendo os botões de ação e as seções
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: InsetSurface(
                  color: TaskColors.panelBackground,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                  offsetY: 4,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    children: [
                      // Barra de ações (Filtrar | Adicionar | Config)
                      const TaskActionBar(),
                      const SizedBox(height: 16),

                      // Lista de seções de status e seus cards
                      for (
                        int sIndex = 0;
                        sIndex < state.sections.length;
                        sIndex++
                      ) ...[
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
                            onToggleExpand: () =>
                                viewModel.toggleExpand(sIndex, tIndex),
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
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Visualizar tarefas canceladas'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                        ),
                      ),

                      // Espaço final na rolagem
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopTitle() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 4),
      child: Row(
        children: [
          SvgPicture.asset(TaskIcons.menu, width: 28, height: 28),
          const SizedBox(width: 12),
          Text(
            'Tarefas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}
