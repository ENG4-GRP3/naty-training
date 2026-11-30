import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/report_file.dart';
import '../../../utils/result.dart';
import 'history_view_model.dart';

/// The timeline as a PDF. The state is whether one is being generated.
class HistoryReportViewModel extends Notifier<bool> {
  @override
  bool build() => false;

  /// The report for the filters on screen: every event they match, not only the
  /// pages loaded so far. Null when one is already being generated.
  Future<Result<ReportFile>?> generate() async {
    if (state) return null;
    state = true;

    final filters = ref.read(historyFiltersProvider);
    final result = await ref
        .read(historyRepositoryProvider)
        .exportReport(
          businessId: filters.business?.id,
          from: filters.from,
          to: filters.to,
        );
    if (ref.mounted) state = false;

    return switch (result) {
      Ok(:final value) => Result.ok(
        ReportFile(
          name: auditReportName(
            businessName: filters.business?.name,
            from: filters.from,
            to: filters.to,
          ),
          bytes: value,
        ),
      ),
      Error(:final error, :final stackTrace) => Result.error(error, stackTrace),
    };
  }
}

final historyReportProvider =
    NotifierProvider.autoDispose<HistoryReportViewModel, bool>(
      HistoryReportViewModel.new,
    );
