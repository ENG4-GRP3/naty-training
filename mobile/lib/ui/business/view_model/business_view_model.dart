import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/business_model.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/masks.dart';
import '../../../utils/result.dart';
import '../../profile/view_model/profile_view_model.dart';
import '../../tasks/view_model/lookups_view_model.dart';
import '../../tasks/view_model/task_list_view_model.dart';

/// Every client company, for the Empresas screen.
class BusinessViewModel extends AsyncNotifier<List<BusinessModel>> {
  @override
  Future<List<BusinessModel>> build() async {
    // Another account must never see the previous one's list
    ref.watch(sessionProvider.select((session) => session.value?.username));
    return switch (await ref.read(businessRepositoryProvider).getBusinesses()) {
      Ok(:final value) => value,
      Error(:final error) => throw error,
    };
  }

  /// Reloads from the server; the current list stays on screen meanwhile.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Object {
      // The failure is in `state` for the screen to render
    }
  }

  /// Creates a company, or saves [draft] over the one with [id]. Not
  /// optimistic: the server decides what sticks (it refuses a repeated CNPJ
  /// or CEP, and ignores the CEP of an edit).
  Future<Result<BusinessModel>> save(BusinessDraft draft, {String? id}) async {
    final repository = ref.read(businessRepositoryProvider);
    final result = id == null
        ? await repository.create(draft)
        : await repository.update(id, draft);

    if (result case Ok(:final value)) {
      state = AsyncData(
        [
          for (final business in _businesses)
            if (business.id != value.id) business,
          value,
        ]..sort(BusinessModel.compareByName),
      );
      // A new company changes no task; a renamed one shows on its tasks
      _companiesChanged(tasksAffected: id != null);
    }
    return result;
  }

  /// Removes the company. Optimistic: it leaves the list at once and comes
  /// back if the server refuses, as it does while tasks still point at it.
  Future<Result<void>> delete(String id) async {
    final businesses = _businesses;
    final index = businesses.indexWhere((b) => b.id == id);
    if (index == -1) return const Result.ok(null);

    final removed = businesses[index];
    state = AsyncData([...businesses]..removeAt(index));
    final result = await ref.read(businessRepositoryProvider).delete(id);
    if (result.isError && !_businesses.any((b) => b.id == id)) {
      state = AsyncData(
        [..._businesses, removed]..sort(BusinessModel.compareByName),
      );
    } else if (result.isOk) {
      _companiesChanged(tasksAffected: true);
    }
    return result;
  }

  /// The task form's company picker lists these, and every task shows its
  /// company's name, so both are read again.
  void _companiesChanged({required bool tasksAffected}) {
    ref.invalidate(businessesProvider);
    if (tasksAffected) ref.invalidate(taskListProvider);
  }

  List<BusinessModel> get _businesses => state.value ?? const [];
}

final businessListProvider =
    AsyncNotifierProvider<BusinessViewModel, List<BusinessModel>>(
      BusinessViewModel.new,
    );

/// Who may add, edit and delete companies.
///
/// The server keeps a USER out of `/business` altogether, but lets supervisors
/// write, so for them this is the only gate. To let them in here as well, use
/// [UserRole.isPrivileged], as the Usuários tab does.
final businessCanManageProvider = Provider<bool>(
  (ref) => ref.watch(currentRoleProvider) == UserRole.admin,
);

/// "Olá, Natália": the profile's first name, or the login while the profile
/// loads or fails, so a profile problem never blocks the screen.
final businessGreetingProvider = Provider<String>((ref) {
  final name =
      ref.watch(profileProvider).value?.firstName ??
      ref.watch(sessionProvider).value?.username;
  return name == null || name.isEmpty ? 'Olá' : 'Olá, $name';
});

/// The four numbers on the cards, over every company (not the filtered ones).
class BusinessSummary {
  const BusinessSummary({
    this.total = 0,
    this.newThisMonth = 0,
    this.pending = 0,
    this.active = 0,
  });

  /// [now] decides which month is "this" one. A company whose creation date
  /// the server did not send is not counted as new.
  factory BusinessSummary.of(
    List<BusinessModel> businesses, {
    required DateTime now,
  }) => BusinessSummary(
    total: businesses.length,
    newThisMonth: businesses.where((b) => b.isCreatedInMonthOf(now)).length,
    pending: businesses
        .where((b) => b.situation == BusinessSituation.pending)
        .length,
    active: businesses
        .where((b) => b.situation == BusinessSituation.active)
        .length,
  );

  final int total;
  final int newThisMonth;
  final int pending;
  final int active;
}

final businessSummaryProvider = Provider<BusinessSummary>((ref) {
  final businesses = ref.watch(businessListProvider).value ?? const [];
  return BusinessSummary.of(businesses, now: DateTime.now());
});

/// Which companies the list shows. The cards and the chips drive the same
/// filter: "Pendentes" is the Pendente chip, and "Novas" narrows any of them
/// to this month.
class BusinessFilter {
  const BusinessFilter({
    this.query = '',
    this.situation,
    this.onlyNewThisMonth = false,
  });

  final String query;

  /// Null shows every situation.
  final BusinessSituation? situation;
  final bool onlyNewThisMonth;

  /// Whether anything narrows the list.
  bool get isActive =>
      situation != null || onlyNewThisMonth || query.trim().isNotEmpty;

  static final _numeric = RegExp(r'^[\d.\-/\s]+$');

  /// Whether [business] passes: by situation, by month, and by name or CNPJ.
  bool matches(BusinessModel business, {required DateTime now}) {
    if (situation != null && business.situation != situation) return false;
    if (onlyNewThisMonth && !business.isCreatedInMonthOf(now)) return false;

    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    if (business.name.toLowerCase().contains(needle)) return true;

    // Typed with or without the mask; only when it looks like a number, so
    // "Loja 2" does not match every CNPJ that has a 2 in it
    final digits = digitsOf(needle);
    return _numeric.hasMatch(needle) &&
        digits.isNotEmpty &&
        business.cnpj.contains(digits);
  }
}

class BusinessFilterViewModel extends Notifier<BusinessFilter> {
  @override
  BusinessFilter build() => const BusinessFilter();

  void search(String query) => state = BusinessFilter(
    query: query,
    situation: state.situation,
    onlyNewThisMonth: state.onlyNewThisMonth,
  );

  /// The chips: null is "Todas".
  void selectSituation(BusinessSituation? situation) => state = BusinessFilter(
    query: state.query,
    situation: situation,
    onlyNewThisMonth: state.onlyNewThisMonth,
  );

  /// The cards: picking the situation already on shows every one again.
  void toggleSituation(BusinessSituation situation) =>
      selectSituation(state.situation == situation ? null : situation);

  void toggleNewThisMonth() => state = BusinessFilter(
    query: state.query,
    situation: state.situation,
    onlyNewThisMonth: !state.onlyNewThisMonth,
  );

  /// The "Total" card: every situation, any month. The search stays.
  void showAll() => state = BusinessFilter(query: state.query);

  void clear() => state = const BusinessFilter();
}

final businessFilterProvider =
    NotifierProvider<BusinessFilterViewModel, BusinessFilter>(
      BusinessFilterViewModel.new,
    );

/// The companies the list shows, after the search and the filters.
final visibleBusinessListProvider = Provider<AsyncValue<List<BusinessModel>>>((
  ref,
) {
  final filter = ref.watch(businessFilterProvider);
  final now = DateTime.now();
  return ref
      .watch(businessListProvider)
      .whenData(
        (businesses) => [
          for (final business in businesses)
            if (filter.matches(business, now: now)) business,
        ],
      );
});
