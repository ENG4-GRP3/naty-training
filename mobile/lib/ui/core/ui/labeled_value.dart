import 'package:flutter/material.dart';
import 'package:velocity_x/velocity_x.dart';

/// A caption above a value — the read-only row used across detail screens.
class LabeledValue extends StatelessWidget {
  const LabeledValue({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return VStack([
      label.text
          .bodySmall(context)
          .color(theme.colorScheme.onSurfaceVariant)
          .make(),
      value.text.bodyLarge(context).make(),
    ], crossAlignment: CrossAxisAlignment.start);
  }
}
