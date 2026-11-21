import 'package:flutter/material.dart';

import '../../../domain/models/business_model.dart';
import '../../core/themes/task_colors.dart';
import 'business_style.dart';

/// Todas | Ativa | Inativa | Pendente: filters the list by situation.
/// `selected == null` means "Todas".
class BusinessStatusChips extends StatelessWidget {
  const BusinessStatusChips({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final BusinessSituation? selected;
  final ValueChanged<BusinessSituation?> onChanged;

  // The order of the mockup
  static const _order = [
    BusinessSituation.active,
    BusinessSituation.inactive,
    BusinessSituation.pending,
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        _chip(
          context,
          label: 'Todas',
          color: BusinessPalette.primary,
          active: selected == null,
          onTap: () => onChanged(null),
        ),
        for (final situation in _order)
          _chip(
            context,
            label: situation.label,
            color: situation.color,
            active: selected == situation,
            onTap: () => onChanged(situation),
          ),
      ],
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required Color color,
    required bool active,
    required VoidCallback onTap,
  }) {
    final colors = TaskColors.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: active,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: color.withValues(alpha: 0.18),
      backgroundColor: Colors.transparent,
      side: BorderSide(color: active ? color : colors.borderSubtle),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
        color: active ? color : colors.textMuted,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
