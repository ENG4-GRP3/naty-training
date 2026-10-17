import 'package:flutter/material.dart';

import '../themes/task_colors.dart';

/// Superfície com a sombra interna do Figma (preto 25%, deslocada para baixo).
class InsetSurface extends StatelessWidget {
  const InsetSurface({
    required this.color,
    required this.borderRadius,
    required this.child,
    this.offsetY = 2,
    this.blurRadius = 4,
    this.shadowColor = TaskColors.shadow,
    super.key,
  });

  final Color color;
  final BorderRadius borderRadius;
  final Widget child;
  final double offsetY;
  final double blurRadius;
  final Color shadowColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: DecoratedBox(
        // Base escura com a cor da superfície deslocada e borrada por cima.
        // O raio faz a cópia deslocada seguir os cantos, sem corte seco.
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: [
            BoxShadow(color: shadowColor),
            BoxShadow(
              color: color,
              offset: Offset(0, offsetY),
              blurRadius: blurRadius,
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
