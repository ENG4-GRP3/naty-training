import 'package:flutter/material.dart';

import '../../../domain/models/task.dart';
import '../../core/themes/dashboard_theme.dart';
import 'task_status_style.dart';

/// Linha rolável de chips: Todos | Agendados | Pendentes | Em treinamento |
/// Treinados | Cancelados, na ordem das abas da tabela web.
/// `selected == null` significa "Todos".
class StatusFilterChips extends StatelessWidget {
  const StatusFilterChips({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final TaskStatus? selected;
  final ValueChanged<TaskStatus?> onChanged;

  static const _order = [
    TaskStatus.scheduled,
    TaskStatus.pending,
    TaskStatus.inTraining,
    TaskStatus.trained,
    TaskStatus.cancelled,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = DashboardColors.of(context);
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _chip(
            colors,
            'Todos',
            colors.primary,
            selected == null,
            () => onChanged(null),
          ),
          for (final status in _order)
            _chip(
              colors,
              status.plural,
              status.colorIn(context),
              selected == status,
              () => onChanged(status),
            ),
        ],
      ),
    );
  }

  Widget _chip(
    DashboardColors colors,
    String label,
    Color color,
    bool active,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: active ? color.withAlpha(60) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: active ? color : colors.outline),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? color : colors.textSecondary,
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
