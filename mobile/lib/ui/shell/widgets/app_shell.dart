import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/user_role.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
import '../../core/themes/dashboard_theme.dart';
import '../../core/ui/app_navigation_bar.dart';
import '../../dashboard/widgets/dashboard_screen.dart';
import '../../dashboard/widgets/trainings_screen.dart';
import '../../my_tasks/widgets/my_tasks_screen.dart';
import '../../profile/widgets/profile_screen.dart';
import '../../tasks/widgets/tasks_screen.dart';
import '../../user/widgets/users_screen.dart';

/// The signed-in app: one page per [AppDestination], switched by the
/// [AppNavigationBar].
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

    return Theme(
      data: DashboardTheme.dark,
      child: Scaffold(
        body: IndexedStack(
          index: _current.index,
          children: [
            for (final destination in AppDestination.values)
              _pageFor(destination, role),
          ],
        ),
        bottomNavigationBar: AppNavigationBar(
          current: _current,
          onSelected: (destination) => setState(() => _current = destination),
        ),
      ),
    );
  }

  Widget _pageFor(AppDestination destination, UserRole role) =>
      switch (destination) {
        AppDestination.dashboard => const DashboardScreen(),
        AppDestination.trainings => const TrainingsScreen(),
        // Tarefas was designed on a light palette with no AppBar, so it brings
        // its own theme and asks for dark status bar icons itself. A USER gets
        // the tasks assigned to them instead of the board they can't manage.
        AppDestination.tasks => Theme(
          data: AppTheme.light,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: role == UserRole.user
                ? const MyTasksScreen()
                : const TasksScreen(),
          ),
        ),
        // Users and Profile also use a light palette, same as Tarefas.
        AppDestination.users => Theme(
          data: AppTheme.light,
          child: const AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: UsersScreen(),
          ),
        ),
        AppDestination.profile => Theme(
          data: AppTheme.light,
          child: const AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: ProfileScreen(),
          ),
        ),
      };
}
