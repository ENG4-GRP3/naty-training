import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/audit_event.dart';
import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/dashboard_theme.dart';
import '../../dashboard/widgets/task_status_style.dart';
import '../../tasks/view_model/lookups_view_model.dart';
import '../../tasks/widgets/task_card.dart';
import '../view_model/history_report_view_model.dart';
import '../view_model/history_view_model.dart';
import 'report_share.dart';

/// Histórico: the deployment timeline, newest first, as the web Dashboard
/// shows it. Quiz attempts carry their score and result. Admins and supervisors
/// can filter by company and export what the filters match as a PDF; a USER
/// can't list the companies, and the server only sends them their own events.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<void> _pickBusiness(BuildContext context, WidgetRef ref) async {
    final current = ref.read(historyFiltersProvider).business;
    // A record tells "chose Todas" (value null) from "closed the sheet" (null)
    final picked = await showModalBottomSheet<({Business? value})>(
      context: context,
      backgroundColor: DashboardColors.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final businesses = ref.watch(businessesProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Filtrar por empresa',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  businesses.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, _) => Text(errorMessageFor(error)),
                    data: (list) => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Todas'),
                          selected: current == null,
                          onSelected: (_) =>
                              Navigator.pop(sheetContext, (value: null)),
                        ),
                        for (final business in list)
                          ChoiceChip(
                            label: Text(business.name),
                            selected: current?.id == business.id,
                            onSelected: (_) =>
                                Navigator.pop(sheetContext, (value: business)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (picked == null) return;
    ref.read(historyFiltersProvider.notifier).setBusiness(picked.value);
  }

  Future<void> _pickDates(BuildContext context, WidgetRef ref) async {
    final filters = ref.read(historyFiltersProvider);
    final today = DateUtils.dateOnly(DateTime.now());
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 3),
      lastDate: today,
      initialDateRange: filters.from != null && filters.to != null
          ? DateTimeRange(start: filters.from!, end: filters.to!)
          : null,
      helpText: 'Período do histórico',
      saveText: 'Aplicar',
    );
    if (range == null) return;
    ref.read(historyFiltersProvider.notifier).setDates(range.start, range.end);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    final filters = ref.watch(historyFiltersProvider);
    final viewModel = ref.read(historyProvider.notifier);
    final isPrivileged = ref.watch(currentRoleProvider).isPrivileged;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        actions: [
          if (isPrivileged)
            IconButton(
              tooltip: 'Filtrar por empresa',
              isSelected: filters.business != null,
              onPressed: () => _pickBusiness(context, ref),
              icon: const Icon(Icons.apartment_outlined),
            ),
          IconButton(
            tooltip: 'Filtrar por período',
            isSelected: filters.from != null,
            onPressed: () => _pickDates(context, ref),
            icon: const Icon(Icons.date_range_outlined),
          ),
          if (isPrivileged)
            _ExportButton(enabled: history.value?.events.isNotEmpty ?? false),
        ],
      ),
      body: RefreshIndicator(
        color: DashboardColors.of(context).primary,
        backgroundColor: DashboardColors.of(context).surfaceHigh,
        onRefresh: viewModel.refresh,
        child: history.when(
          skipLoadingOnRefresh: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _Message(
            message: errorMessageFor(error),
            onRetry: viewModel.refresh,
          ),
          data: (state) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              if (filters.isActive) _ActiveFilters(filters: filters),
              if (state.events.isEmpty)
                const _Message(
                  message: 'Nenhum evento encontrado para este filtro.',
                )
              else
                ..._timeline(state.events),
              if (state.loadMoreError case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    error,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (state.hasMore)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Center(
                    child: state.isLoadingMore
                        ? const CircularProgressIndicator()
                        : OutlinedButton(
                            onPressed: viewModel.loadMore,
                            child: const Text('Carregar mais'),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The events, with a heading whenever the day changes.
  List<Widget> _timeline(List<AuditEvent> events) {
    final items = <Widget>[];
    DateTime? day;
    for (final event in events) {
      final eventDay = DateUtils.dateOnly(event.at);
      if (eventDay != day) {
        day = eventDay;
        items.add(_DayHeading(day: eventDay));
      }
      items.add(_EventCard(event: event));
    }
    return items;
  }
}

/// Generates the PDF of what the filters match and opens the share sheet.
class _ExportButton extends ConsumerWidget {
  const _ExportButton({required this.enabled});

  final bool enabled;

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final share = ref.read(reportSharerProvider);
    final result = await ref.read(historyReportProvider.notifier).generate();
    // Whoever left the screen no longer wants a share sheet on top of the next
    if (result == null || !context.mounted) return;

    switch (result) {
      case Ok(:final value):
        final box = context.findRenderObject() as RenderBox?;
        try {
          await share(
            value,
            origin: box == null
                ? null
                : box.localToGlobal(Offset.zero) & box.size,
          );
        } on Object {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Não foi possível compartilhar o relatório.'),
            ),
          );
        }
      case Error(:final error):
        messenger.showSnackBar(SnackBar(content: Text(errorMessageFor(error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final generating = ref.watch(historyReportProvider);
    return IconButton(
      tooltip: generating ? 'Gerando PDF' : 'Exportar PDF',
      onPressed: enabled && !generating ? () => _export(context, ref) : null,
      icon: generating
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.picture_as_pdf_outlined),
    );
  }
}

class _ActiveFilters extends ConsumerWidget {
  const _ActiveFilters({required this.filters});

  final HistoryFilters filters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(historyFiltersProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          if (filters.business case final business?)
            InputChip(
              label: Text(business.name),
              avatar: const Icon(Icons.apartment_outlined, size: 18),
              onDeleted: () => viewModel.setBusiness(null),
              deleteButtonTooltipMessage: 'Remover filtro de empresa',
            ),
          if (filters.from case final from?)
            InputChip(
              label: Text(
                '${formatTaskDate(from)} – '
                '${formatTaskDate(filters.to ?? from)}',
              ),
              avatar: const Icon(Icons.date_range_outlined, size: 18),
              onDeleted: () => viewModel.setDates(null, null),
              deleteButtonTooltipMessage: 'Remover filtro de período',
            ),
        ],
      ),
    );
  }
}

class _DayHeading extends StatelessWidget {
  const _DayHeading({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final label = switch (today.difference(day).inDays) {
      0 => 'Hoje',
      1 => 'Ontem',
      _ => formatTaskDate(day),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: DashboardColors.of(context).textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final AuditEvent event;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final status = event.status;
    final accent =
        status?.colorIn(context) ?? DashboardColors.of(context).outline;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: DashboardColors.of(context).surface,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accent, width: 4)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  event.taskName,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _time(event.at),
                style: text.bodySmall?.copyWith(
                  color: DashboardColors.of(context).textSecondary,
                ),
              ),
            ],
          ),
          if (event.businessName.isNotEmpty)
            Text(
              event.businessName,
              style: text.bodySmall?.copyWith(
                color: DashboardColors.of(context).textSecondary,
              ),
            ),
          const SizedBox(height: 8),
          if (event.isQuiz) ...[
            QuizResultBadge(event: event),
            const SizedBox(height: 6),
          ],
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: event.actor,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: ' ${event.description}'),
              ],
            ),
            style: text.bodyMedium,
          ),
          if (status != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(status.icon, size: 14, color: status.colorIn(context)),
                const SizedBox(width: 4),
                Text(
                  status.label,
                  style: text.labelSmall?.copyWith(
                    color: status.colorIn(context),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _time(DateTime at) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(at.hour)}:${two(at.minute)}';
  }
}

/// "Questionário 80% · Aprovado", green or red, as on the web timeline.
class QuizResultBadge extends StatelessWidget {
  const QuizResultBadge({required this.event, super.key});

  final AuditEvent event;

  @override
  Widget build(BuildContext context) {
    final passed = event.action == AuditAction.quizPassed;
    final label = [
      'Questionário',
      if (event.score case final score?) '$score%',
    ].join(' ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: passed ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label · ${passed ? 'Aprovado' : 'Reprovado'}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: passed ? const Color(0xFF065F46) : const Color(0xFF991B1B),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: DashboardColors.of(context).textSecondary),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
        ],
      ),
    );
    // On its own it fills the screen, and still pulls to refresh
    if (onRetry == null) return content;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [content],
    );
  }
}
