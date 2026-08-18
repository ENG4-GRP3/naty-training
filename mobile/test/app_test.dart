import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/app.dart';
import 'package:training/config/providers.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/routing/routes.dart';
import 'package:training/ui/home/widgets/home_screen.dart';
import 'package:training/utils/result.dart';

import 'support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;

  setUp(() => authRepository = FakeAuthRepository());
  tearDown(() => authRepository.dispose());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          backendStatusRepositoryProvider.overrideWithValue(
            FakeBackendStatusRepository(const Result.ok('url')),
          ),
        ],
        child: const NatyTrainingApp(),
      ),
    );
    await tester.pump();
  }

  testWidgets('boots to the home route', (tester) async {
    await pumpApp(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('an unknown route lands on the fallback screen', (tester) async {
    await pumpApp(tester);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed('/does-not-exist');
    await tester.pumpAndSettle();

    expect(find.text('Not found'), findsOneWidget);
    expect(find.textContaining('/does-not-exist'), findsOneWidget);
  });

  test('the router resolves the home route', () {
    final route = AppRouter.onGenerateRoute(
      const RouteSettings(name: Routes.home),
    );

    expect(route.settings.name, Routes.home);
  });
}
