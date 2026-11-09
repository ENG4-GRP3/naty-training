import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/settings/settings_repository.dart';
import 'package:training/domain/models/app_exception.dart';
import 'package:training/domain/models/profile.dart';
import 'package:training/domain/models/theme_preference.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/ui/profile/widgets/change_password_screen.dart';
import 'package:training/ui/profile/widgets/profile_screen.dart';
import 'package:training/utils/result.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeMeRepository meRepository;
  late SettingsRepositoryMemory settings;

  setUp(() {
    settings = SettingsRepositoryMemory();
    authRepository = FakeAuthRepository(session: sessionFor('natalia'));
    meRepository = FakeMeRepository(
      profile: const Profile(
        id: 'person-1',
        username: 'natalia',
        name: 'Natália Hang',
        email: 'natalia@naty.com.br',
        role: UserRole.supervisor,
      ),
    );
  });
  tearDown(() => authRepository.dispose());

  Future<void> pumpProfile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          settingsRepositoryProvider.overrideWithValue(settings),
          meRepositoryProvider.overrideWithValue(meRepository),
        ],
        child: const MaterialApp(
          home: ProfileScreen(),
          onGenerateRoute: AppRouter.onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String text) => find.widgetWithText(TextField, text);

  testWidgets('shows the signed-in user from the API', (tester) async {
    await pumpProfile(tester);

    expect(find.text('Olá, Natália'), findsOneWidget);
    expect(field('Natália Hang'), findsOneWidget);
    expect(field('natalia@naty.com.br'), findsOneWidget);
    expect(find.text('natalia'), findsOneWidget);
    expect(find.text('Supervisor'), findsOneWidget);
    expect(find.text('Ativo'), findsOneWidget);
    expect(find.text('NH'), findsOneWidget);
    // Removed until the backend stores them
    expect(find.text('CPF:'), findsNothing);
    expect(find.text('Google:'), findsNothing);
  });

  testWidgets('Aparência switches to the dark theme and keeps it', (
    tester,
  ) async {
    await pumpProfile(tester);

    await tester.ensureVisible(find.text('Escuro'));
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();

    expect(settings.themePreference, ThemePreference.dark);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Escuro'),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('Salvar sends the edited fields', (tester) async {
    await pumpProfile(tester);

    await tester.enterText(field('Natália Hang'), 'Natália H.');
    await tester.enterText(
      find.widgetWithText(TextField, 'DDD + número'),
      '45999991234',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(meRepository.profile.name, 'Natália H.');
    expect(meRepository.profile.phone, '45999991234');
    expect(find.text('Perfil salvo!'), findsOneWidget);
    expect(find.text('Olá, Natália'), findsOneWidget);
  });

  testWidgets('a refused save explains why and keeps the edit', (tester) async {
    meRepository.failure = const ApiException(
      'Informe um email válido',
      statusCode: 400,
    );
    await pumpProfile(tester);

    await tester.enterText(field('natalia@naty.com.br'), 'natalia@');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe um email válido'), findsOneWidget);
    expect(field('natalia@'), findsOneWidget);
  });

  testWidgets('Alterar Senha opens its screen', (tester) async {
    await pumpProfile(tester);

    await tester.tap(find.text('Alterar Senha'));
    await tester.pumpAndSettle();

    expect(find.byType(ChangePasswordScreen), findsOneWidget);
  });

  testWidgets('Sair ends the session', (tester) async {
    await pumpProfile(tester);

    await tester.ensureVisible(find.text('Sair'));
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();

    expect(authRepository.currentSession, isNull);
  });

  testWidgets('a profile that cannot load offers to try again', (tester) async {
    meRepository = _UnreachableMe();
    await pumpProfile(tester);

    expect(find.text('Erro ao conectar com o servidor.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });
}

class _UnreachableMe extends FakeMeRepository {
  @override
  Future<Result<Profile>> getProfile() async =>
      const Result.error(NetworkException());
}
