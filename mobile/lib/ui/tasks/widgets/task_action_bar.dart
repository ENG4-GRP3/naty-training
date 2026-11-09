import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../../core/ui/raised_surface.dart';

/// Barra de ações superiores contendo botões de Filtrar, Adicionar e Configurações.
class TaskActionBar extends StatelessWidget {
  const TaskActionBar({
    this.onFilterTap,
    this.onAddTap,
    this.onSettingsTap,
    super.key,
  });

  final VoidCallback? onFilterTap;
  final VoidCallback? onAddTap;
  final VoidCallback? onSettingsTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Botão Filtrar (com ícone em formato de funil clássico)
          Expanded(
            child: TaskPillButton(
              icon: TaskIcons.filter,
              label: 'Filtrar',
              onTap: onFilterTap,
            ),
          ),
          const SizedBox(width: 10),

          // Botão Adicionar (com ícone de bloco/quadrado com lápis na diagonal);
          // sem [onAddTap] o perfil não pode criar tarefas e o botão some
          if (onAddTap != null) ...[
            Expanded(
              child: TaskPillButton(
                icon: TaskIcons.add,
                label: 'Adicionar',
                onTap: onAddTap,
              ),
            ),
            const SizedBox(width: 10),
          ],

          // Botão Ícone de Configuração (engrenagem redonda dentada)
          _buildCircleButton(
            context,
            icon: TaskIcons.settings,
            onTap: onSettingsTap,
          ),
        ],
      ),
    );
  }

  Widget _buildCircleButton(
    BuildContext context, {
    required String icon,
    VoidCallback? onTap,
  }) {
    return RaisedSurface(
      radius: 23,
      dropOffsetY: 2,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: SvgPicture.asset(
              icon,
              width: 18,
              height: 18,
              colorFilter: TaskColors.of(context).iconFilter,
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão em pílula (ícone | rótulo) com as sombras dos botões do Figma.
class TaskPillButton extends StatelessWidget {
  const TaskPillButton({
    required this.icon,
    required this.label,
    this.onTap,
    super.key,
  });

  final String icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return RaisedSurface(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  icon,
                  width: 18,
                  height: 18,
                  colorFilter: TaskColors.of(context).iconFilter,
                ),
                const SizedBox(width: 4),
                Text(
                  '|',
                  style: TextStyle(
                    color: TaskColors.of(context).divider,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: TaskColors.of(context).textDark,
                    ),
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
