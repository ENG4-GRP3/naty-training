import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/assignment.dart';
import '../../../routing/routes.dart';
import '../../core/error_message.dart';
import '../../core/themes/task_colors.dart';
import '../../tasks/widgets/board_task_card.dart';
import '../../tasks/widgets/task_card.dart';
import '../../tasks/widgets/task_progress_sheet.dart';
import '../../tasks/widgets/tasks_page.dart';
import '../view_model/my_tasks_view_model.dart';

/// The Tarefas tab of the USER role: the tasks assigned to them, directly or
/// through a queue. Opening one starts its quiz.
class MyTasksScreen extends ConsumerWidget {
  const MyTasksScreen({super.key});

  void _open(BuildContext context, MyAssignment assignment) {
    if (!assignment.hasQuiz) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esta tarefa ainda não tem questionário. Ela será concluída '
            'pelo responsável.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pushNamed(Routes.quiz, arguments: assignment.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myTasksProvider);
    final viewModel = ref.read(myTasksProvider.notifier);

    return TasksPage(
      title: 'Minhas Tarefas',
      onRefresh: viewModel.refresh,
      children: [
        const SizedBox(height: 8),
        ...mine.when(
          // The list on screen stays while a refresh runs
          skipLoadingOnRefresh: true,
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
              onAction: viewModel.refresh,
            ),
          ],
          data: (assignments) => assignments.isEmpty
              ? const [
                  BoardMessage(
                    message:
                        'Nenhuma tarefa atribuída a você. Quando receber '
                        'uma, ela aparece aqui.',
                  ),
                ]
              : [
                  for (final assignment in assignments)
                    _AssignmentCard(
                      assignment: assignment,
                      onTap: () => _open(context, assignment),
                    ),
                ],
        ),
      ],
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.assignment, required this.onTap});

  final MyAssignment assignment;
  final VoidCallback onTap;

  String get _quizLine {
    if (!assignment.hasQuiz) return 'Sem questionário';
    final count = assignment.questionCount;
    final questions = '$count ${count == 1 ? 'pergunta' : 'perguntas'}';
    if (assignment.isCompleted) {
      return '$questions · aprovado com ${assignment.bestScore ?? 0}%';
    }
    if (assignment.attempts == 0) return '$questions · ainda não respondido';
    final tries =
        '${assignment.attempts} '
        '${assignment.attempts == 1 ? 'tentativa' : 'tentativas'}';
    return '$questions · $tries · melhor nota ${assignment.bestScore ?? 0}%';
  }

  @override
  Widget build(BuildContext context) {
    final date = assignment.completedAt ?? assignment.assignedAt;
    final action = switch (assignment.status) {
      _ when !assignment.hasQuiz => null,
      AssignmentStatus.completed => 'Ver resultado',
      AssignmentStatus.inProgress => 'Tentar novamente',
      AssignmentStatus.pending => 'Responder questionário',
    };

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: TaskColors.of(context).cardBackground,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: TaskColors.shadow,
            blurRadius: 4,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: assignment.isCompleted
                    ? const Color(0xFF18BD95)
                    : TaskColors.purpleHeader,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      assignment.isCompleted
                          ? Icons.verified_rounded
                          : Icons.quiz_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        assignment.taskName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            assignment.businessName,
                            style: TextStyle(
                              fontSize: 13,
                              color: TaskColors.of(context).textDark,
                            ),
                          ),
                        ),
                        AssignmentStatusChip(status: assignment.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _quizLine,
                      style: TextStyle(
                        fontSize: 12,
                        color: TaskColors.of(context).textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        // The date gives way first on a narrow screen
                        Expanded(
                          child: date == null
                              ? const SizedBox.shrink()
                              : Text(
                                  '${assignment.isCompleted ? 'Concluída' : 'Recebida'}'
                                  ' em ${formatTaskDate(date)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: TaskColors.of(context).textSubtle,
                                  ),
                                ),
                        ),
                        if (action != null)
                          Flexible(
                            flex: 0,
                            child: Text(
                              action,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: TaskColors.purpleHeader,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (action != null)
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: TaskColors.purpleHeader,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
