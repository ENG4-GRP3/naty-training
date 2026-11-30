import 'package:flutter/material.dart';

import '../themes/task_colors.dart';
import 'inset_surface.dart';

/// Superfície dos botões do Figma: sombra projetada + sombra interna.
class RaisedSurface extends StatelessWidget {
  const RaisedSurface({
    required this.child,
    this.radius = 22,
    this.dropOffsetY = 4,
    this.innerShadowColor = TaskColors.shadow,
    super.key,
  });

  final Widget child;
  final double radius;
  final double dropOffsetY;
  final Color innerShadowColor;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: TaskColors.shadow,
            offset: Offset(0, dropOffsetY),
            blurRadius: 4,
          ),
        ],
      ),
      child: InsetSurface(
        color: TaskColors.of(context).raised,
        borderRadius: borderRadius,
        shadowColor: innerShadowColor,
        child: child,
      ),
    );
  }
}
