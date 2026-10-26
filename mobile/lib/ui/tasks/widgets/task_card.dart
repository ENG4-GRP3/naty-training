import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../domain/models/task_models.dart';
import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../../core/ui/inset_surface.dart';

/// Card de tarefa individual do Kanban, com suporte a expansão e exibição de detalhes.
class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.task,
    this.onToggleExpand,
    this.onEdit,
    this.onToggleStep,
    this.onToggleShowAllSteps,
    this.headerColor = TaskColors.purpleHeader,
    super.key,
  });

  final TaskItem task;
  final VoidCallback? onToggleExpand;
  final VoidCallback? onEdit;
  final ValueChanged<int>? onToggleStep;
  final VoidCallback? onToggleShowAllSteps;
  final Color headerColor;

  // Fundo das caixas Fixo/Etapas no Figma
  static const Color _boxColor = Color(0xFFF0F0F0);

  // Etapas visíveis antes do "Ver mais"
  static const int _collapsedStepCount = 3;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: TaskColors.cardBackground,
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

            // Corpo expansível com tags de perfil e checklist de etapas
            if (task.isExpanded) _buildExpandedBody(),

            // Rodapé com a data da tarefa
            _buildFooter(),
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
                        task.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: onEdit,
                      child: SvgPicture.asset(
                        TaskIcons.pencil,
                        width: 9,
                        height: 9,
                      ),
                    ),
                  ],
                ),
              ),
              // Seta aponta para a direita no SVG; gira para baixo quando aberto
              RotatedBox(
                quarterTurns: task.isExpanded ? 1 : 0,
                child: SvgPicture.asset(TaskIcons.arrow, width: 6, height: 6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedBody() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (task.roles.isNotEmpty) ...[
            const Text(
              'Fixo',
              style: TextStyle(
                fontSize: 11,
                color: TaskColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            InsetSurface(
              color: _boxColor,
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
                    children: task.roles.map(_buildRoleChip).toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (task.steps.isNotEmpty) ...[
            const Text(
              'Etapas',
              style: TextStyle(
                fontSize: 11,
                color: TaskColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            InsetSurface(
              color: _boxColor,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: List.generate(
                    _visibleStepCount,
                    (index) => _buildStepItem(task.steps[index], index),
                  ),
                ),
              ),
            ),
            if (task.steps.length > _collapsedStepCount) _buildShowMoreButton(),
            const SizedBox(height: 4),
          ],
          if (task.description != null && task.description!.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                task.description!,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF9CA3AF),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  int get _visibleStepCount => task.showAllSteps
      ? task.steps.length
      : task.steps.length.clamp(0, _collapsedStepCount);

  Widget _buildShowMoreButton() {
    return InkWell(
      onTap: onToggleShowAllSteps,
      child: Padding(
        padding: const EdgeInsets.only(top: 6, left: 4, bottom: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              task.showAllSteps ? 'Ver menos' : 'Ver mais',
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF9CA3AF),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              task.showAllSteps
                  ? Icons.keyboard_arrow_up
                  : Icons.keyboard_arrow_down,
              size: 12,
              color: const Color(0xFF9CA3AF),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleChip(TaskRoleTag role) {
    return InsetSurface(
      color: Color(role.colorHex),
      borderRadius: BorderRadius.circular(20),
      offsetY: 1,
      blurRadius: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Text(
          role.label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildStepItem(TaskStepItem step, int index) {
    return InkWell(
      onTap: () => onToggleStep?.call(index),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: step.isDone
                      ? TaskColors.purpleHeader
                      : const Color(0xFF9CA3AF),
                  width: 1.5,
                ),
                color: step.isDone
                    ? TaskColors.purpleHeader
                    : Colors.transparent,
              ),
              child: step.isDone
                  ? const Icon(Icons.check, size: 10, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                step.title,
                style: TextStyle(
                  fontSize: 11,
                  color: const Color(0xFF6B7280),
                  fontWeight: FontWeight.w400,
                  decoration: step.isDone ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(TaskIcons.calendar, width: 8, height: 9),
          const SizedBox(width: 4),
          Text(
            'Data: ${task.date}',
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF9CA3AF),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
