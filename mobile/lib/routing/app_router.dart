import 'package:flutter/material.dart';

import '../ui/business/widgets/business_dashboard_screen.dart';
import '../ui/core/themes/dashboard_theme.dart';
import '../ui/department/widgets/departments_screen.dart';
import '../ui/history/widgets/history_screen.dart';
import '../ui/core/ui/app_navigation_bar.dart';
import '../ui/login/widgets/forgot_password_screen.dart';
import '../ui/core/ui/privileged_only.dart';
import '../ui/core/ui/themed_page.dart';
import '../ui/login/widgets/login_screen.dart';
import '../ui/profile/widgets/change_password_screen.dart';
import '../ui/quiz/widgets/quiz_screen.dart';
import '../ui/shell/widgets/app_shell.dart';
import '../ui/tasks/widgets/cancelled_tasks_screen.dart';
import 'routes.dart';

/// Route table for the app.
///
/// Deliberately plain `onGenerateRoute` — swap in `go_router` once nested
/// navigation or deep links are needed.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      Routes.login => MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
        settings: settings,
      ),
      Routes.forgotPassword => MaterialPageRoute<void>(
        builder: (_) => const ForgotPasswordScreen(),
        settings: settings,
      ),
      Routes.dashboard => MaterialPageRoute<void>(
        builder: (_) => const AppShell(),
        settings: settings,
      ),
      Routes.tasks => MaterialPageRoute<void>(
        builder: (_) =>
            const AppShell(initialDestination: AppDestination.tasks),
        settings: settings,
      ),
      Routes.cancelledTasks => MaterialPageRoute<void>(
        builder: (context) => ThemedPage(
          theme: Theme.of(context),
          child: const PrivilegedOnly(child: CancelledTasksScreen()),
        ),
        settings: settings,
      ),
      Routes.changePassword => MaterialPageRoute<void>(
        builder: (context) => ThemedPage(
          theme: Theme.of(context),
          child: const ChangePasswordScreen(),
        ),
        settings: settings,
      ),
      // Same palette as the Dashboard it is opened from
      Routes.history => MaterialPageRoute<void>(
        builder: (context) => ThemedPage(
          theme: DashboardTheme.of(Theme.of(context).brightness),
          child: const HistoryScreen(),
        ),
        settings: settings,
      ),
      // Light or dark as picked in Perfil, like the other pages with no AppBar
      Routes.business => MaterialPageRoute<void>(
        builder: (context) => ThemedPage(
          theme: Theme.of(context),
          child: const PrivilegedOnly(child: BusinessDashboardScreen()),
        ),
        settings: settings,
      ),
      // The palette of Usuários, which it is opened from
      Routes.departments => MaterialPageRoute<void>(
        builder: (context) => ThemedPage(
          theme: Theme.of(context),
          child: const PrivilegedOnly(child: DepartmentsScreen()),
        ),
        settings: settings,
      ),
      Routes.quiz when settings.arguments is String => MaterialPageRoute<void>(
        builder: (context) => ThemedPage(
          theme: Theme.of(context),
          child: QuizScreen(assignmentId: settings.arguments! as String),
        ),
        settings: settings,
      ),
      _ => MaterialPageRoute<void>(
        builder: (_) => _UnknownRouteScreen(name: settings.name),
        settings: settings,
      ),
    };
  }
}

class _UnknownRouteScreen extends StatelessWidget {
  const _UnknownRouteScreen({this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not found')),
      body: Center(child: Text('No route defined for "${name ?? ''}".')),
    );
  }
}
