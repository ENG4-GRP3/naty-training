import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/audit_event.dart';
import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';

/// What the timeline is narrowed to: one company and a range of days.
class HistoryFilters {
  const HistoryFilters({this.business, this.from, this.to});

  final Business? business;
  final DateTime? from;
  final DateTime? to;

  bool get isActive => business != null || from != null || to != null;
}

class HistoryFiltersViewModel extends Notifier<HistoryFilters> {
  @override
  HistoryFilters build() => const HistoryFilters();

  /// Null shows every company again.
  void setBusiness(Business? business) => state = HistoryFilters(
    business: business,
    from: state.from,
    to: state.to,
  );

  /// Both inclusive; nulls clear the range.
  void setDates(DateTime? from, DateTime? to) =>
      state = HistoryFilters(business: state.business, from: from, to: to);

  void clear() => state = const HistoryFilters();
}

final historyFiltersProvider =
    NotifierProvider.autoDispose<HistoryFiltersViewModel, HistoryFilters>(
      HistoryFiltersViewModel.new,
    );

/// The timeline loaded so far, newest first.
class HistoryState {
  const HistoryState({
    this.events = const [],
    this.hasMore = false,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<AuditEvent> events;

  /// The last page came back full, so there may be older events.
  final bool hasMore;
  final bool isLoadingMore;
  final String? loadMoreError;

  HistoryState copyWith({
    List<AuditEvent>? events,
    bool? hasMore,
    bool? isLoadingMore,
    String? loadMoreError,
  }) => HistoryState(
    events: events ?? this.events,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: loadMoreError,
  );
}

/// The deployment timeline (audit trail), a page at a time. The server
/// already limits it to what the signed-in user may see: everything for
/// admins and supervisors, their own tasks and attempts for a USER.
class HistoryViewModel extends AsyncNotifier<HistoryState> {
  static const pageSize = 30;

  @override
  Future<HistoryState> build() async {
    ref.watch(sessionProvider.select((session) => session.value?.username));
    final events = switch (await _page(ref.watch(historyFiltersProvider), 1)) {
      Ok(:final value) => value,
      Error(:final error) => throw error,
    };
    return HistoryState(events: events, hasMore: events.length == pageSize);
  }

  Future<Result<List<AuditEvent>>> _page(HistoryFilters filters, int page) =>
      ref
          .read(historyRepositoryProvider)
          .getHistory(
            businessId: filters.business?.id,
            from: filters.from,
            to: filters.to,
            page: page,
            size: pageSize,
          );

  /// Reloads from the first page; the current list stays on screen meanwhile.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Object {
      // The failure is in `state` for the screen to render
    }
  }

  /// Appends the next page of older events.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    final page = current.events.length ~/ pageSize + 1;
    final result = await _page(ref.read(historyFiltersProvider), page);
    final latest = state.value ?? current;

    switch (result) {
      case Ok(:final value):
        final known = {for (final event in latest.events) event.id};
        state = AsyncData(
          latest.copyWith(
            events: [
              ...latest.events,
              for (final event in value)
                if (!known.contains(event.id)) event,
            ],
            hasMore: value.length == pageSize,
            isLoadingMore: false,
          ),
        );
      case Error(:final error):
        state = AsyncData(
          latest.copyWith(
            isLoadingMore: false,
            loadMoreError: errorMessageFor(error),
          ),
        );
    }
  }
}

final historyProvider =
    AsyncNotifierProvider.autoDispose<HistoryViewModel, HistoryState>(
      HistoryViewModel.new,
    );
