import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/user_role.dart';
import '../../../routing/routes.dart';
import '../../core/themes/dashboard_theme.dart';
import '../../core/ui/app_navigation_bar.dart';
import '../../core/ui/themed_page.dart';
import '../../dashboard/widgets/dashboard_screen.dart';
import '../../dashboard/widgets/trainings_screen.dart';
import '../../my_tasks/widgets/my_tasks_screen.dart';
import '../../profile/widgets/profile_screen.dart';
import '../../tasks/widgets/tasks_screen.dart';
import '../../user/widgets/users_screen.dart';

/// The signed-in app: one page per [AppDestination] the role may open, switched
/// by the [AppNavigationBar]. The other pages are not built at all, so they
/// request nothing.
///
/// Pages sit in an [IndexedStack], so changing tabs keeps each one's scroll
/// position, filters and loaded data.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    this.initialDestination = AppDestination.dashboard,
    super.key,
  });

  final AppDestination initialDestination;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late AppDestination _current = widget.initialDestination;

  @override
  Widget build(BuildContext context) {
    // Signing out and a failed token refresh both end the session; either
    // way, go back to login with nothing left to pop back into.
    ref.listen(sessionProvider, (previous, next) {
      if (previous?.value != null && next.value == null) {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(Routes.login, (_) => false);
      }
    });

    final role = ref.watch(currentRoleProvider);
    final destinations = AppDestination.forRole(role);
    // A refreshed token can carry a lower role, which loses the open tab
    final current = destinations.contains(_current)
        ? _current
        : AppDestination.dashboard;
    // The light or dark theme picked in Perfil, before the Dashboard's
    final pageTheme = Theme.of(context);

    return Theme(
      data: DashboardTheme.of(pageTheme.brightness),
      child: Scaffold(
        body: IndexedStack(
          index: destinations.indexOf(current),
          children: [
            for (final destination in destinations)
              KeyedSubtree(
                key: ValueKey(destination),
                child: _pageFor(destination, role, pageTheme),
              ),
          ],
        ),
        bottomNavigationBar: AppNavigationBar(
          destinations: destinations,
          current: current,
          onSelected: (destination) => setState(() => _current = destination),
        ),
      ),
    );
  }

  Widget _pageFor(
    AppDestination destination,
    UserRole role,
    ThemeData pageTheme,
  ) => switch (destination) {
    AppDestination.dashboard => const DashboardScreen(),
    AppDestination.trainings => const TrainingsScreen(),
    // Tarefas, Usuários and Perfil have no AppBar and follow the light or
    // dark theme. A USER gets the tasks assigned to them instead of the
    // board they can't manage.
    AppDestination.tasks => ThemedPage(
      theme: pageTheme,
      child: role == UserRole.user
          ? const MyTasksScreen()
          : const TasksScreen(),
    ),
    AppDestination.users => ThemedPage(
      theme: pageTheme,
      child: const UsersScreen(),
    ),
    AppDestination.profile => ThemedPage(
      theme: pageTheme,
      child: const ProfileScreen(),
    ),
  };
}
