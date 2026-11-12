import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../domain/models/assignment.dart';
import '../../../domain/models/task.dart';
import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../../core/ui/inset_surface.dart';

/// Card de tarefa individual do Kanban, com suporte a expansão e exibição de detalhes.
class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.task,
    this.isExpanded = false,
    this.showAllSteps = false,
    this.onToggleExpand,
    this.onEdit,
    this.onActions,
    this.onToggleStep,
    this.onToggleShowAllSteps,
    this.onShowProgress,
    this.headerColor = TaskColors.purpleHeader,
    super.key,
  });

  final Task task;
  final bool isExpanded;
  final bool showAllSteps;
  final VoidCallback? onToggleExpand;
  final VoidCallback? onEdit;

  /// Opens the card's actions (mover, agendar, cancelar…); also on long press.
  final VoidCallback? onActions;
  final ValueChanged<int>? onToggleStep;
  final VoidCallback? onToggleShowAllSteps;

  /// Opens who the task reaches and how far each of them has got.
  final VoidCallback? onShowProgress;
  final Color headerColor;

  // Etapas visíveis antes do "Ver mais"
  static const int _collapsedStepCount = 3;

  @override
  Widget build(BuildContext context) {
    final colors = TaskColors.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: TaskColors.shadow,
            blurRadius: 4,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabeçalho com Título, Botão de Edição e Seta de Expansão
            _buildHeader(),

            // Para quem a tarefa foi atribuída e quantos já foram aprovados
            if (task.assignee != null || task.hasQuiz) _buildAssignment(colors),

            // Corpo expansível com filas e checklist de etapas
            if (isExpanded) _buildExpandedBody(colors),

            // Rodapé com ações e a data da tarefa
            _buildFooter(colors),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Material(
      color: headerColor,
      child: InkWell(
        onTap: onToggleExpand,
        onLongPress: onActions,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              SvgPicture.asset(TaskIcons.taskList, width: 13, height: 13),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        task.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (onEdit != null) ...[
                      const SizedBox(width: 4),
                      // Alvo de toque maior que o ícone de 9px do Figma
                      Semantics(
                        button: true,
                        label: 'Editar tarefa',
                        child: InkResponse(
                          onTap: onEdit,
                          radius: 16,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: SvgPicture.asset(
                              TaskIcons.pencil,
                              width: 9,
                              height: 9,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Seta aponta para a direita no SVG; gira para baixo quando aberto
              RotatedBox(
                quarterTurns: isExpanded ? 1 : 0,
                child: SvgPicture.asset(TaskIcons.arrow, width: 6, height: 6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Fila Suporte · 2 de 5 aprovados" with a bar, always visible so the
  /// admin follows progress without opening the card.
  Widget _buildAssignment(TaskColors colors) {
    final assignee = task.assignee;
    final progress = task.progress;
    final summary = [
      if (assignee != null) assignee.label else 'Sem atribuição',
      if (task.hasQuiz && progress.assigned > 0)
        '${progress.completed} de ${progress.assigned} '
            '${progress.assigned == 1 ? 'aprovado' : 'aprovados'}'
      else if (task.hasQuiz)
        'Questionário com ${task.quizQuestionCount} '
            '${task.quizQuestionCount == 1 ? 'pergunta' : 'perguntas'}',
    ].join(' · ');

    return Material(
      color: colors.cardBackground,
      child: InkWell(
        onTap: assignee == null ? null : onShowProgress,
        child: Semantics(
          button: assignee != null && onShowProgress != null,
          label: assignee != null && onShowProgress != null
              ? 'Ver progresso: $summary'
              : null,
          excludeSemantics: assignee != null && onShowProgress != null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      switch (assignee?.type) {
                        AssigneeType.queue => Icons.groups_outlined,
                        AssigneeType.user => Icons.person_outline_rounded,
                        null => Icons.quiz_outlined,
                      },
                      size: 16,
                      color: TaskColors.purpleHeader,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        summary,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textDark,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (assignee != null && onShowProgress != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: colors.textMuted,
                      ),
                  ],
                ),
                if (task.hasQuiz && progress.assigned > 0) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.fraction,
                      minHeight: 6,
                      backgroundColor: colors.borderSubtle,
                      color: TaskColors.purpleHeader,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedBody(TaskColors colors) {
    final details = [
      if (task.businessName.isNotEmpty) task.businessName,
      if (task.responsible.isNotEmpty) 'Responsável: ${task.responsible}',
    ].join(' • ');

    return Container(
      color: colors.cardBackground,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (task.queues.isNotEmpty) ...[
            Text(
              'Fixo',
              style: TextStyle(
                fontSize: 11,
                color: colors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            InsetSurface(
              color: colors.box,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: task.queues.map(_buildQueueChip).toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (task.steps.isNotEmpty) ...[
            Text(
              'Etapas',
              style: TextStyle(
                fontSize: 11,
                color: colors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            InsetSurface(
              color: colors.box,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: List.generate(
                    _visibleStepCount,
                    (index) => _buildStepItem(task.steps[index], index, colors),
                  ),
                ),
              ),
            ),
            if (task.steps.length > _collapsedStepCount)
              _buildShowMoreButton(colors),
            const SizedBox(height: 4),
          ],
          if (details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                details,
                style: TextStyle(
                  fontSize: 10,
                  color: colors.textSubtle,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
        ],
      ),
    );
  }

  int get _visibleStepCount => showAllSteps
      ? task.steps.length
      : task.steps.length.clamp(0, _collapsedStepCount);

  Widget _buildShowMoreButton(TaskColors colors) {
    return InkWell(
      onTap: onToggleShowAllSteps,
      child: Padding(
        padding: const EdgeInsets.only(top: 6, left: 4, bottom: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              showAllSteps ? 'Ver menos' : 'Ver mais',
              style: TextStyle(
                fontSize: 10,
                color: colors.textSubtle,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              showAllSteps
                  ? Icons.keyboard_arrow_up
                  : Icons.keyboard_arrow_down,
              size: 12,
              color: colors.textSubtle,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueChip(String queue) {
    return InsetSurface(
      color: TaskColors.queue(queue),
      borderRadius: BorderRadius.circular(20),
      offsetY: 1,
      blurRadius: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Text(
          queue,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildStepItem(TaskStep step, int index, TaskColors colors) {
    return InkWell(
      onTap: onToggleStep == null ? null : () => onToggleStep!(index),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: step.done
                      ? TaskColors.purpleHeader
                      : colors.textSubtle,
                  width: 1.5,
                ),
                color: step.done ? TaskColors.purpleHeader : Colors.transparent,
              ),
              child: step.done
                  ? const Icon(Icons.check, size: 10, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                step.name,
                style: TextStyle(
                  fontSize: 11,
                  color: colors.stepText,
                  fontWeight: FontWeight.w400,
                  decoration: step.done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(TaskColors colors) {
    final date = task.completeAt ?? task.createdAt;

    return Container(
      color: colors.cardBackground,
      padding: const EdgeInsets.only(left: 4, right: 14),
      child: Row(
        children: [
          if (onActions != null)
            IconButton(
              tooltip: 'Ações',
              visualDensity: VisualDensity.compact,
              iconSize: 18,
              color: colors.textMuted,
              onPressed: onActions,
              icon: const Icon(Icons.more_horiz_rounded),
            )
          else
            const SizedBox(height: 32),
          const Spacer(),
          if (date != null) ...[
            SvgPicture.asset(TaskIcons.calendar, width: 8, height: 9),
            const SizedBox(width: 4),
            Text(
              'Data: ${formatTaskDate(date)}',
              style: TextStyle(
                fontSize: 11,
                color: colors.textSubtle,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// dd/MM/yyyy, as the web board shows dates.
String formatTaskDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}
