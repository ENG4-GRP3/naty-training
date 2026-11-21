import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/business_model.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/profile_colors.dart';
import '../../core/themes/task_colors.dart';
import '../view_model/business_view_model.dart';
import 'business_card.dart';
import 'business_form_sheet.dart';
import 'business_metric_card.dart';
import 'business_status_chips.dart';
import 'business_style.dart';

/// Empresas: the client companies, with four counters that double as
/// filters, a search, the situation chips and one card per company.
///
/// Everyone sees the list; only whoever [businessCanManageProvider] allows
/// adds, edits (tap the card) and deletes (swipe left, or the bin) companies.
/// The server does not check the role on `/business`, so that gate is the
/// app's own.
class BusinessDashboardScreen extends ConsumerStatefulWidget {
  const BusinessDashboardScreen({super.key});

  @override
  ConsumerState<BusinessDashboardScreen> createState() =>
      _BusinessDashboardScreenState();
}

class _BusinessDashboardScreenState
    extends ConsumerState<BusinessDashboardScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<bool> _confirmDelete(BusinessModel business) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir empresa'),
        content: Text(
          'Deseja excluir a empresa "${business.name}"? Esta ação não pode '
          'ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// The company leaves the list at once; if the server refuses (it does
  /// while tasks still point at it) it comes back with the reason.
  Future<void> _delete(BusinessModel business) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(businessListProvider.notifier)
        .delete(business.id);

    switch (result) {
      case Ok():
        messenger.showSnackBar(
          SnackBar(content: Text('${business.name} foi excluída.')),
        );
      case Error(:final error):
        messenger.showSnackBar(SnackBar(content: Text(errorMessageFor(error))));
    }
  }

  Future<void> _confirmAndDelete(BusinessModel business) async {
    if (await _confirmDelete(business)) await _delete(business);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final summary = ref.watch(businessSummaryProvider);
    final filter = ref.watch(businessFilterProvider);
    final visible = ref.watch(visibleBusinessListProvider);
    final canManage = ref.watch(businessCanManageProvider);
    final filters = ref.read(businessFilterProvider.notifier);

    final noCardSelected = filter.situation == null && !filter.onlyNewThisMonth;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.heading,
        scrolledUnderElevation: 0,
        title: Text(
          'Empresas',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: colors.value,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: BusinessPalette.primary,
        onRefresh: ref.read(businessListProvider.notifier).refresh,
        child: CustomScrollView(
          // Pull-to-refresh must work on a short list too
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Text(
                  ref.watch(businessGreetingProvider),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.heading,
                  ),
                ),
              ),
            ),

            // Métricas 2x2
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: BusinessMetricCard(
                            title: 'Total de Empresas',
                            value: summary.total,
                            color: BusinessPalette.blue,
                            icon: Icons.apartment_rounded,
                            selected: noCardSelected,
                            onTap: filters.showAll,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: BusinessMetricCard(
                            title: 'Novas Empresas (Mês)',
                            value: summary.newThisMonth,
                            color: BusinessPalette.green,
                            icon: Icons.calendar_month_rounded,
                            selected: filter.onlyNewThisMonth,
                            onTap: filters.toggleNewThisMonth,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: BusinessMetricCard(
                            title: 'Empresas Pendentes',
                            value: summary.pending,
                            color: BusinessPalette.red,
                            icon: Icons.error_outline_rounded,
                            selected:
                                filter.situation == BusinessSituation.pending,
                            onTap: () => filters.toggleSituation(
                              BusinessSituation.pending,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: BusinessMetricCard(
                            title: 'Empresas Ativas',
                            value: summary.active,
                            color: BusinessPalette.orange,
                            icon: Icons.check_circle_outline_rounded,
                            selected:
                                filter.situation == BusinessSituation.active,
                            onTap: () => filters.toggleSituation(
                              BusinessSituation.active,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Busca, Novo e chips
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSearchRow(
                        canManage: canManage,
                        query: filter.query,
                      ),
                      const SizedBox(height: 10),
                      BusinessStatusChips(
                        selected: filter.situation,
                        onChanged: filters.selectSituation,
                      ),
                      if (filter.isActive && visible.hasValue) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${visible.value!.length} de ${summary.total} '
                          'empresas',
                          style: TextStyle(
                            fontSize: 12,
                            color: TaskColors.of(context).textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            _buildList(visible, canManage: canManage),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchRow({required bool canManage, required String query}) {
    final viewModel = ref.read(businessFilterProvider.notifier);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: viewModel.search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por nome ou CNPJ',
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        viewModel.search('');
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ),
        if (canManage) ...[
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => showBusinessForm(context),
            style: FilledButton.styleFrom(
              backgroundColor: BusinessPalette.primary,
              minimumSize: const Size(0, 48),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Novo'),
          ),
        ],
      ],
    );
  }

  /// The list as a sliver: loading, the error with a retry, nothing to show,
  /// or one card per company.
  Widget _buildList(
    AsyncValue<List<BusinessModel>> visible, {
    required bool canManage,
  }) {
    Widget message(String text, {VoidCallback? onRetry}) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: TaskColors.of(context).textMuted),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: const Text('Tentar novamente'),
              ),
          ],
        ),
      ),
    );

    return visible.when(
      skipLoadingOnRefresh: true,
      loading: () => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => message(
        errorMessageFor(error),
        onRetry: ref.read(businessListProvider.notifier).refresh,
      ),
      data: (businesses) {
        if (businesses.isEmpty) {
          return message(
            ref.read(businessFilterProvider).isActive
                ? 'Nenhuma empresa corresponde aos filtros.'
                : 'Nenhuma empresa cadastrada.',
          );
        }
        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverList.separated(
            itemCount: businesses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) =>
                _buildItem(businesses[index], canManage: canManage),
          ),
        );
      },
    );
  }

  Widget _buildItem(BusinessModel business, {required bool canManage}) {
    if (!canManage) return BusinessCard(business: business);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Dismissible(
        key: ValueKey(business.id),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => _confirmDelete(business),
        // The list drops it right away, so the Dismissible leaves the tree
        onDismissed: (_) => _delete(business),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          color: BusinessPalette.red,
          child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
        ),
        child: BusinessCard(
          business: business,
          onTap: () => showBusinessForm(context, editing: business),
          onDelete: () => _confirmAndDelete(business),
        ),
      ),
    );
  }
}
