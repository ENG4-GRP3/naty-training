import 'package:flutter/material.dart';

import '../../../domain/models/task.dart';
import '../../core/themes/dashboard_theme.dart';
import 'task_status_style.dart';

/// Card de métrica (Agendados / Pendentes / Em treinamento / Treinados), com
/// a cor do status sobre a superfície escura.
class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.status,
    required this.value,
    this.selected = false,
    this.onTap,
    super.key,
  });

  final TaskStatus status;
  final int value;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = status.colorIn(context);
    final text = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: '${status.plural}: $value',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                color.withAlpha(selected ? 60 : 34),
                DashboardColors.of(context).surface,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: color.withAlpha(selected ? 230 : 70),
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.plural,
                  style: text.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$value',
                      style: text.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                    const Spacer(),
                    Icon(status.icon, color: color, size: 36),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
