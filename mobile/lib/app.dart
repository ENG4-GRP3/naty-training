import 'package:flutter/material.dart';

import 'routing/app_router.dart';
import 'routing/routes.dart';
import 'ui/core/themes/app_theme.dart';

/// Root widget. Kept free of DI setup so widget tests can mount it directly
/// inside their own `ProviderScope`.
class NatyTrainingApp extends StatelessWidget {
  const NatyTrainingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NatyTraining',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      initialRoute: Routes.login,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
