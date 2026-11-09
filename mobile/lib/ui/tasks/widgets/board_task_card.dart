import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/task.dart';
import '../../core/themes/task_colors.dart';
import '../view_model/task_board_view_model.dart';
import '../view_model/task_list_view_model.dart';
import 'task_actions.dart';
import 'task_card.dart';
import 'task_form_sheet.dart';
import 'task_progress_sheet.dart';

/// A [TaskCard] wired to its board: open/closed state comes from [board],
/// and every change goes through the shared task list.
class BoardTaskCard extends ConsumerWidget {
  const BoardTaskCard({
    required this.board,
    required this.task,
    required this.firstTaskId,
    this.headerColor = TaskColors.purpleHeader,
    super.key,
  });

  final TaskBoard board;
  final Task task;

  /// The card that starts open, until the user opens or closes one.
  final String? firstTaskId;
  final Color headerColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(taskBoardProvider(board));
    final boardViewModel = ref.read(taskBoardProvider(board).notifier);

    return TaskCard(
      task: task,
      headerColor: headerColor,
      isExpanded: state.isExpanded(task, firstTaskId: firstTaskId),
      showAllSteps: state.showingAllSteps.contains(task.id),
      onToggleExpand: () =>
          boardViewModel.toggleExpanded(task.id, firstTaskId: firstTaskId),
      onToggleShowAllSteps: () => boardViewModel.toggleShowAllSteps(task.id),
      onToggleStep: (index) async {
        final messenger = ScaffoldMessenger.of(context);
        final result = await ref
            .read(taskListProvider.notifier)
            .toggleStep(task.id, index);
        reportTaskFailure(messenger, result);
      },
      onEdit: () => showTaskForm(context, editing: task),
      onActions: () => showTaskActions(context, ref, task),
      onShowProgress: () => showTaskProgress(context, task),
    );
  }
}

/// Centered line of text with an optional action, for loading failures and
/// empty boards.
class BoardMessage extends StatelessWidget {
  const BoardMessage({
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: TaskColors.of(context).textMuted,
              fontSize: 13,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
