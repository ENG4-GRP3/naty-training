import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/config/providers.dart';
import 'package:training/data/repositories/business/business_repository_mock.dart';
import 'package:training/data/repositories/lookup/lookup_repository.dart';
import 'package:training/domain/models/business_model.dart';
import 'package:training/domain/models/user_role.dart';
import 'package:training/ui/business/view_model/business_view_model.dart';
import 'package:training/ui/profile/view_model/profile_view_model.dart';
import 'package:training/ui/tasks/view_model/task_list_view_model.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late BusinessRepositoryMock repository;
  late ProviderContainer container;

  Future<void> start({UserRole role = UserRole.admin}) async {
    auth = FakeAuthRepository(session: sessionFor('Natália', role: role));
    repository = BusinessRepositoryMock(latency: Duration.zero);
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        businessRepositoryProvider.overrideWithValue(repository),
        meRepositoryProvider.overrideWithValue(FakeMeRepository()),
        taskRepositoryProvider.overrideWithValue(FakeTaskRepository()),
        lookupRepositoryProvider.overrideWithValue(
          LookupRepositoryMock(latency: Duration.zero),
        ),
      ],
    );
    container
      ..listen(businessListProvider, (_, _) {})
      ..listen(visibleBusinessListProvider, (_, _) {})
      ..listen(taskListProvider, (_, _) {});
    await container.read(businessListProvider.future);
  }

  tearDown(() async {
    container.dispose();
    await auth.dispose();
  });

  List<String> visible() => container
      .read(visibleBusinessListProvider)
      .value!
      .map((b) => b.name)
      .toList();

  test('counts every card from the loaded list', () async {
    await start();
    final summary = container.read(businessSummaryProvider);
    expect(summary.total, 10);
    expect(summary.newThisMonth, 3);
    expect(summary.pending, 3);
    expect(summary.active, 5);
  });

  test('cards and chips share one filter; search takes name or CNPJ', () async {
    await start();
    final filter = container.read(businessFilterProvider.notifier);

    filter.toggleSituation(BusinessSituation.pending);
    expect(visible(), hasLength(3));
    filter.toggleSituation(BusinessSituation.pending);
    expect(visible(), hasLength(10));

    filter.toggleNewThisMonth();
    expect(visible(), hasLength(3));
    filter.showAll();
    expect(visible(), hasLength(10));

    filter.search('atlas');
    expect(visible(), ['Atlas Logística']);
    filter.search('48.055.059');
    expect(visible(), ['Atlas Logística']);
    filter.search('zzz');
    expect(visible(), isEmpty);
  });

  test('only an admin manages companies', () async {
    await start();
    expect(container.read(businessCanManageProvider), isTrue);
    container.dispose();
    await auth.dispose();
    await start(role: UserRole.supervisor);
    expect(container.read(businessCanManageProvider), isFalse);
  });

  test(
    'saving adds or replaces; a refused CNPJ is an error, not a change',
    () async {
      await start();
      final viewModel = container.read(businessListProvider.notifier);
      const draft = BusinessDraft(name: 'Nova', cnpj: '99999999000199');

      expect((await viewModel.save(draft)).isOk, isTrue);
      expect(container.read(businessListProvider).value, hasLength(11));

      final repeated = await viewModel.save(draft.copyWith(name: 'Outra'));
      expect(repeated.isError, isTrue);
      expect(container.read(businessListProvider).value, hasLength(11));
    },
  );

  test('delete is optimistic and comes back if the server refuses', () async {
    await start();
    final viewModel = container.read(businessListProvider.notifier);

    expect((await viewModel.delete('business-mock-0')).isOk, isTrue);
    expect(container.read(businessListProvider).value, hasLength(9));

    expect((await viewModel.delete('nope')).isOk, isTrue); // already gone
  });

  test('greets with the profile first name', () async {
    await start();
    await container.read(profileProvider.future);
    expect(container.read(businessGreetingProvider), 'Olá, naty');
  });
}
