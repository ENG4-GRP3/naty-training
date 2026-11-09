import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/core/themes/app_theme.dart';
import '../ui/core/ui/app_navigation_bar.dart';
import '../ui/login/widgets/forgot_password_screen.dart';
import '../ui/login/widgets/login_screen.dart';
import '../ui/profile/widgets/change_password_screen.dart';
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
      // Same light palette and dark status bar icons as the Tarefas tab
      Routes.cancelledTasks => MaterialPageRoute<void>(
        builder: (_) => Theme(
          data: AppTheme.light,
          child: const AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: CancelledTasksScreen(),
          ),
        ),
        settings: settings,
      ),
      Routes.changePassword => MaterialPageRoute<void>(
        builder: (_) => Theme(
          data: AppTheme.light,
          child: const AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: ChangePasswordScreen(),
          ),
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
