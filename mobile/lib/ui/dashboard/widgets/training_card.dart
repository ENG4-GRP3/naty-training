import 'package:flutter/material.dart';

import '../../../domain/models/task.dart';
import '../../core/themes/dashboard_theme.dart';
import 'task_status_style.dart';

/// Cada linha da tabela web vira um card vertical no mobile.
class TrainingCard extends StatelessWidget {
  const TrainingCard({required this.training, this.onTap, super.key});

  final Task training;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Material(
      color: DashboardColors.of(context).surfaceHigh,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      training.name,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  StatusPill(status: training.status),
                ],
              ),
              const SizedBox(height: 12),
              _InfoRow(
                icon: Icons.business_rounded,
                text: training.businessName,
              ),
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.person_outline_rounded,
                text: training.responsible,
              ),
              if (training.queues.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final department in training.queues)
                      _DepartmentChip(department),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({required this.status, super.key});

  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final color = status.colorIn(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(46),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(150)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: DashboardColors.of(context).textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: DashboardColors.of(context).textSecondary,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _DepartmentChip extends StatelessWidget {
  const _DepartmentChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: DashboardColors.of(context).primary.withAlpha(140),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: DashboardColors.of(context).primary,
          fontSize: 11.5,
        ),
      ),
    );
  }
}
