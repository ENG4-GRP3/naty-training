import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../../core/ui/raised_surface.dart';

/// Botão inferior flutuante/em pílula para acessar tarefas Canceladas.
class CancelledButton extends StatelessWidget {
  const CancelledButton({this.onTap, super.key});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return RaisedSurface(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(TaskIcons.cancelled, width: 20, height: 20),
                const SizedBox(width: 8),
                const Text(
                  '|',
                  style: TextStyle(color: Color(0xFFD0D3D9), fontSize: 14),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Canceladas',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: TaskColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
