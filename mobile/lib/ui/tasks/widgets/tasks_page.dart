import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../../core/ui/inset_surface.dart';

/// Estrutura das telas de Tarefas: menu + título no topo e o painel com
/// sombra interna onde a lista rola.
class TasksPage extends StatelessWidget {
  const TasksPage({
    required this.title,
    required this.children,
    this.onRefresh,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// Pull-to-refresh, when the page shows server data.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TaskColors.of(context).background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopTitle(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: InsetSurface(
                  color: TaskColors.of(context).panelBackground,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                  offsetY: 4,
                  child: _withRefresh(
                    ListView(
                      // Pull-to-refresh must work even when the list is short
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      children: children,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _withRefresh(Widget list) {
    final refresh = onRefresh;
    if (refresh == null) return list;
    return RefreshIndicator(
      color: TaskColors.purpleHeader,
      onRefresh: refresh,
      child: list,
    );
  }

  Widget _buildTopTitle() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 4),
      child: Row(
        children: [
          SvgPicture.asset(TaskIcons.menu, width: 28, height: 28),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
