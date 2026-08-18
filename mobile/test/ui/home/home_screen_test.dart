import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/ui/core/themes/app_theme.dart';
import 'package:training/ui/home/widgets/home_screen.dart';
import 'package:training/utils/result.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;

  setUp(() => authRepository = FakeAuthRepository());
  tearDown(() => authRepository.dispose());

  Future<void> pumpHome(
    WidgetTester tester, {
    required FakeBackendStatusRepository statusRepository,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          backendStatusRepositoryProvider.overrideWithValue(statusRepository),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pump();
  }

  testWidgets('renders the environment and a signed-out session', (
    tester,
  ) async {
    await pumpHome(
      tester,
      statusRepository: FakeBackendStatusRepository(const Result.ok('url')),
    );

    expect(find.text('NatyTraining'), findsOneWidget);
    expect(find.text('Signed out'), findsOneWidget);
    expect(find.text('Check backend connection'), findsOneWidget);
  });

  testWidgets('shows the username and role once signed in', (tester) async {
    await pumpHome(
      tester,
      statusRepository: FakeBackendStatusRepository(const Result.ok('url')),
    );

    await authRepository.signIn(username: 'naty', password: 'correct');
    await tester.pump();

    expect(find.text('naty (user)'), findsOneWidget);
  });

  testWidgets('a successful probe reports the URL that answered', (
    tester,
  ) async {
    await pumpHome(
      tester,
      statusRepository: FakeBackendStatusRepository(
        const Result.ok('http://10.0.2.2:8080'),
      ),
    );

    await tester.tap(find.text('Check backend connection'));
    await tester.pumpAndSettle();

    expect(find.text('http://10.0.2.2:8080'), findsWidgets);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });

  testWidgets('a failed probe reports the reason', (tester) async {
    await pumpHome(
      tester,
      statusRepository: FakeBackendStatusRepository(
        const Result.error(NetworkException('no route to host')),
      ),
    );

    await tester.tap(find.text('Check backend connection'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.textContaining('no route to host'), findsOneWidget);
  });

  testWidgets('the button is disabled while a probe is in flight', (
    tester,
  ) async {
    final statusRepository = FakeBackendStatusRepository(const Result.ok('url'))
      ..gate = Completer<void>();
    await pumpHome(tester, statusRepository: statusRepository);

    await tester.tap(find.text('Check backend connection'));
    await tester.pump();

    expect(find.text('Checking…'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(HomeScreen.checkBackendButtonKey))
          .onPressed,
      isNull,
    );

    statusRepository.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Check backend connection'), findsOneWidget);
  });
}
