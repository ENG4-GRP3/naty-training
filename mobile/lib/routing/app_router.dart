import 'package:flutter/material.dart';

import '../ui/dashboard/widgets/dashboard_shell.dart';
import '../ui/home/widgets/home_screen.dart';
import '../ui/tasks/widgets/tasks_screen.dart';
import 'routes.dart';

/// Route table for the app.
///
/// Deliberately plain `onGenerateRoute` — swap in `go_router` once nested
/// navigation or deep links are needed.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      Routes.home => MaterialPageRoute<void>(
        builder: (_) => const HomeScreen(),
        settings: settings,
      ),
      Routes.tasks => MaterialPageRoute<void>(
        builder: (_) => const TasksScreen(),
        settings: settings,
      ),
      Routes.dashboard => MaterialPageRoute<void>(
        builder: (_) => const DashboardShell(),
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
