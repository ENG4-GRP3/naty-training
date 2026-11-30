import 'package:flutter/material.dart';

import '../../../domain/models/user_role.dart';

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

  /// The destinations [role] may open, in bar order. People are managed by
  /// admins and supervisors; a USER reaches only their own profile, in Perfil.
  static List<AppDestination> forRole(UserRole role) => [
    for (final destination in values)
      if (destination != users || role.isPrivileged) destination,
  ];
}

/// Bottom bar that switches between [destinations].
///
/// Stateless on purpose: the shell owns which destination is current, so the
/// bar can be reused or tested without any screens behind it.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    required this.destinations,
    required this.current,
    required this.onSelected,
    super.key,
  });

  final List<AppDestination> destinations;

  /// One of [destinations].
  final AppDestination current;
  final ValueChanged<AppDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: destinations.indexOf(current),
      onTap: (index) => onSelected(destinations[index]),
      // Four items default to `shifting`, which hides the unselected labels
      type: BottomNavigationBarType.fixed,
      items: [
        for (final destination in destinations)
          BottomNavigationBarItem(
            icon: Icon(destination.icon),
            activeIcon: Icon(destination.selectedIcon),
            label: destination.label,
          ),
      ],
    );
  }
}
