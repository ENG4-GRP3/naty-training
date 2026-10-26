import 'package:flutter/material.dart';

/// Top-level screens of the signed-in app, in bottom-bar order.
enum AppDestination {
  dashboard('Dashboard', Icons.dashboard_outlined, Icons.dashboard_rounded),
  trainings('Treinamentos', Icons.school_outlined, Icons.school_rounded),
  tasks('Tarefas', Icons.view_kanban_outlined, Icons.view_kanban_rounded),
  users('Usuários', Icons.group_outlined, Icons.group_rounded),
  profile('Perfil', Icons.person_outline_rounded, Icons.person_rounded);

  const AppDestination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Bottom bar that switches between the [AppDestination]s.
///
/// Stateless on purpose: the shell owns which destination is current, so the
/// bar can be reused or tested without any screens behind it.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    required this.current,
    required this.onSelected,
    super.key,
  });

  final AppDestination current;
  final ValueChanged<AppDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: current.index,
      onTap: (index) => onSelected(AppDestination.values[index]),
      // Four items default to `shifting`, which hides the unselected labels
      type: BottomNavigationBarType.fixed,
      items: [
        for (final destination in AppDestination.values)
          BottomNavigationBarItem(
            icon: Icon(destination.icon),
            activeIcon: Icon(destination.selectedIcon),
            label: destination.label,
          ),
      ],
    );
  }
}
