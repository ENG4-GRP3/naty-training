import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/business/business_repository.dart';
import 'package:training/data/repositories/business/business_repository_mock.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/data/repositories/settings/settings_repository.dart';
import 'package:training/domain/models/business_model.dart';
import 'package:training/domain/models/session.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/routing/app_router.dart';
import 'package:training/routing/routes.dart';
import 'package:training/ui/business/widgets/business_dashboard_screen.dart';
import 'package:training/ui/department/widgets/departments_screen.dart';
import 'package:training/ui/login/widgets/login_screen.dart';
import 'package:training/ui/shell/widgets/app_shell.dart';
import 'package:training/ui/tasks/widgets/cancelled_tasks_screen.dart';
import 'package:training/utils/result.dart';

import '../support/fakes.dart';

/// Pages a USER could still open by typing their URL into the web build.
const _gated = <String, Type>{
  Routes.business: BusinessDashboardScreen,
  Routes.departments: DepartmentsScreen,
  Routes.cancelledTasks: CancelledTasksScreen,
};

void main() {
  late FakeAuthRepository authRepository;
  late FakeTaskRepository taskRepository;
  late FakePersonRepository personRepository;
  late _CountingBusinessRepository businessRepository;

  setUp(() {
    taskRepository = FakeTaskRepository();
    personRepository = FakePersonRepository();
    businessRepository = _CountingBusinessRepository();
  });
  tearDown(() => authRepository.dispose());

  /// Opens [route] with nothing underneath, as a URL does.
  Future<void> open(
    WidgetTester tester,
    String route, {
    Session? session,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    authRepository = FakeAuthRepository(session: session);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepository),
          taskRepositoryProvider.overrideWithValue(taskRepository),
          personRepositoryProvider.overrideWithValue(personRepository),
          businessRepositoryProvider.overrideWithValue(businessRepository),
          departmentRepositoryProvider.overrideWithValue(
            FakeDepartmentRepository(),
          ),
          meRepositoryProvider.overrideWithValue(FakeMeRepository()),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepositoryMemory(),
          ),
          assignmentRepositoryProvider.overrideWithValue(
            FakeAssignmentRepository(),
          ),
          lookupRepositoryProvider.overrideWithValue(
            LookupRepositoryMock(latency: Duration.zero),
          ),
        ],
        child: MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          onGenerateInitialRoutes: (_) => [
            AppRouter.onGenerateRoute(RouteSettings(name: route)),
          ],
        ),
      ),
    );
  }

  for (final MapEntry(key: route, value: page) in _gated.entries) {
    testWidgets('$route is closed to a USER, and loads nothing', (
      tester,
    ) async {
      await open(
        tester,
        route,
        session: sessionFor('Maria', role: UserRole.user),
      );
      await tester.pumpAndSettle();

      expect(find.byType(page), findsNothing);
      expect(find.textContaining('Apenas administradores'), findsOneWidget);
      expect(taskRepository.loadCount, 0);
      expect(personRepository.loadCount, 0);
      expect(businessRepository.loadCount, 0);

      await tester.tap(find.text('Voltar ao início'));
      await tester.pumpAndSettle();
      expect(find.byType(AppShell), findsOneWidget);
    });

    for (final role in [UserRole.supervisor, UserRole.admin]) {
      testWidgets('$route opens for ${role.name} from the first frame', (
        tester,
      ) async {
        await open(tester, route, session: sessionFor('Ana', role: role));

        expect(find.byType(page), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byType(page), findsOneWidget);
      });
    }
  }

  testWidgets('signed out, a closed page leads to login', (tester) async {
    await open(tester, Routes.business);
    await tester.pumpAndSettle();
    expect(find.byType(BusinessDashboardScreen), findsNothing);

    await tester.tap(find.text('Voltar ao início'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}

class _CountingBusinessRepository implements BusinessRepository {
  final _store = BusinessRepositoryMock(latency: Duration.zero);
  int loadCount = 0;

  @override
  Future<Result<List<BusinessModel>>> getBusinesses() {
    loadCount++;
    return _store.getBusinesses();
  }

  @override
  Future<Result<BusinessModel>> create(BusinessDraft draft) =>
      _store.create(draft);

  @override
  Future<Result<BusinessModel>> update(String id, BusinessDraft draft) =>
      _store.update(id, draft);

  @override
  Future<Result<void>> delete(String id) => _store.delete(id);
}
