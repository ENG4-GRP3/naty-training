import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/app.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/data/repositories/settings/settings_repository.dart';
import 'package:training/domain/models/theme_preference.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/routing/routes.dart';
import 'package:training/ui/core/themes/dashboard_theme.dart';
import 'package:training/ui/core/themes/login_colors.dart';
import 'package:training/ui/core/ui/app_navigation_bar.dart';
import 'package:training/ui/dashboard/widgets/dashboard_screen.dart';
import 'package:training/ui/login/widgets/login_screen.dart';
import 'package:training/ui/shell/widgets/app_shell.dart';

import 'support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late SettingsRepositoryMemory settings;

  setUp(() {
    authRepository = FakeAuthRepository();
    settings = SettingsRepositoryMemory();
  });
  tearDown(() => authRepository.dispose());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          settingsRepositoryProvider.overrideWithValue(settings),
          taskRepositoryProvider.overrideWithValue(FakeTaskRepository()),
          meRepositoryProvider.overrideWithValue(FakeMeRepository()),
          lookupRepositoryProvider.overrideWithValue(
            LookupRepositoryMock(latency: Duration.zero),
          ),
          assignmentRepositoryProvider.overrideWithValue(
            FakeAssignmentRepository(),
          ),
          personRepositoryProvider.overrideWithValue(FakePersonRepository()),
          historyRepositoryProvider.overrideWithValue(FakeHistoryRepository()),
        ],
        child: const NatyTrainingApp(),
      ),
    );
    await tester.pump();
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).first, 'naty');
    await tester.enterText(find.byType(TextField).last, 'correct');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
  }

  testWidgets('boots to the login screen', (tester) async {
    await pumpApp(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('signing in lands on the dashboard with nothing to go back to', (
    tester,
  ) async {
    await pumpApp(tester);

    await signIn(tester);

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
    );
  });

  testWidgets('Perfil shows who signed in, and Sair returns to login', (
    tester,
  ) async {
    await pumpApp(tester);
    await signIn(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(AppNavigationBar),
        matching: find.text(AppDestination.profile.label),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Olá, naty'), findsOneWidget);

    await tester.ensureVisible(find.text('Sair'));
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    expect(authRepository.currentSession, isNull);
  });

  testWidgets('opens on the theme saved by the last launch', (tester) async {
    settings.themePreference = ThemePreference.dark;
    await pumpApp(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  for (final (preference, login, dashboard) in [
    (ThemePreference.light, LoginColors.light, DashboardColors.light),
    (ThemePreference.dark, LoginColors.dark, DashboardColors.dark),
  ]) {
    testWidgets('login and Dashboard follow the ${preference.name} theme', (
      tester,
    ) async {
      settings.themePreference = preference;
      await pumpApp(tester);

      Color background() =>
          tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor!;
      expect(background(), login.background);

      await signIn(tester);
      final dashboardTheme = Theme.of(
        tester.element(find.byType(DashboardScreen)),
      );
      expect(dashboardTheme.scaffoldBackgroundColor, dashboard.background);
    });
  }

  testWidgets('an unknown route lands on the fallback screen', (tester) async {
    await pumpApp(tester);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed('/does-not-exist');
    await tester.pumpAndSettle();

    expect(find.text('Not found'), findsOneWidget);
    expect(find.textContaining('/does-not-exist'), findsOneWidget);
  });

  test('the router resolves the login route', () {
    final route = AppRouter.onGenerateRoute(
      const RouteSettings(name: Routes.login),
    );

    expect(route.settings.name, Routes.login);
  });
}
