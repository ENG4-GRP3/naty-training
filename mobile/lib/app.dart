import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/providers.dart';
import 'routing/app_router.dart';
import 'routing/routes.dart';
import 'ui/core/themes/app_theme.dart';

/// Root widget. Kept free of DI setup so widget tests can mount it directly
/// inside their own `ProviderScope`.
class NatyTrainingApp extends ConsumerWidget {
  const NatyTrainingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A session restored from the last launch skips the login screen
    final signedIn = ref.watch(authRepositoryProvider).isAuthenticated;

    return MaterialApp(
      title: 'NatyTraining',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      initialRoute: signedIn ? Routes.dashboard : Routes.login,
      // Only the initial route itself: the default would also push its parent
      // `/`, leaving the login screen under the dashboard for Back to reach
      onGenerateInitialRoutes: (initialRoute) => [
        AppRouter.onGenerateRoute(RouteSettings(name: initialRoute)),
      ],
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
