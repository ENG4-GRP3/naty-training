import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../routing/routes.dart';
import '../../core/error_message.dart';
import '../../core/themes/dashboard_theme.dart';
import '../../tasks/view_model/task_list_view_model.dart';
import '../../tasks/widgets/task_form_sheet.dart';
import '../view_model/dashboard_view_model.dart';
import 'metric_card.dart';
import 'status_filter_chips.dart';
import 'training_card.dart';

/// Aba Dashboard: métricas por situação, busca, filtros e lista de treinamentos.
///
/// A USER only gets their own trainings from the server, and neither creates
/// trainings nor opens the companies.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // A falha aparece na tela pelo AsyncError
  Future<void> _reload() => ref.read(taskListProvider.notifier).refresh();

  void _clearFilters() {
    _searchController.clear();
    ref.read(dashboardFiltersProvider.notifier).clear();
  }

  Future<void> _openDepartmentFilter(List<String> departments) async {
    final current = ref.read(dashboardFiltersProvider).department;
    // Record distingue "escolheu Todos" (value null) de "fechou a folha" (null)
    final result = await showModalBottomSheet<({String? value})>(
      context: context,
      backgroundColor: DashboardColors.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filtrar por departamento',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Todos'),
                    selected: current == null,
                    onSelected: (_) =>
                        Navigator.pop(sheetContext, (value: null)),
                  ),
                  for (final department in departments)
                    ChoiceChip(
                      label: Text(department),
                      selected: current == department,
                      onSelected: (_) =>
                          Navigator.pop(sheetContext, (value: department)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null) return;
    ref.read(dashboardFiltersProvider.notifier).selectDepartment(result.value);
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(dashboardSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        leading: Icon(
          Icons.dashboard_customize_outlined,
          color: DashboardColors.of(context).textSecondary,
        ),
        actions: [
          if (ref.watch(currentRoleProvider).isPrivileged)
            IconButton(
              tooltip: 'Empresas',
              onPressed: () => Navigator.of(context).pushNamed(Routes.business),
              icon: const Icon(Icons.business_rounded),
            ),
          // The audit timeline, as the web Dashboard shows it
          IconButton(
            tooltip: 'Histórico',
            onPressed: () => Navigator.of(context).pushNamed(Routes.history),
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: summary.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(error: error, onRetry: _reload),
        data: _buildContent,
      ),
    );
  }

  Widget _buildContent(DashboardSummary summary) {
    final filters = ref.watch(dashboardFiltersProvider);
    final viewModel = ref.read(dashboardFiltersProvider.notifier);
    final items = filters.apply(summary.trainings);
    final name = summary.userName ?? '';
    final canAdd = ref.watch(currentRoleProvider).isPrivileged;

    return RefreshIndicator(
      color: DashboardColors.of(context).primary,
      backgroundColor: DashboardColors.of(context).surfaceHigh,
      onRefresh: _reload,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Text(
                name.isEmpty ? 'Olá' : 'Olá, $name',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          // Métricas 2x2
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                for (final status in dashboardMetrics)
                  MetricCard(
                    status: status,
                    value: summary.countFor(status),
                    selected: filters.status == status,
                    onTap: () => viewModel.toggleStatus(status),
                  ),
              ],
            ),
          ),

          // Busca, filtro por departamento, chips e cabeçalho da lista
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: viewModel.search,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Buscar',
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: DashboardColors.of(context).textSecondary,
                            ),
                            suffixIcon: filters.query.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      _searchController.clear();
                                      viewModel.search('');
                                    },
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Badge(
                        isLabelVisible: filters.department != null,
                        smallSize: 9,
                        backgroundColor: DashboardColors.of(context).secondary,
                        child: IconButton.filledTonal(
                          tooltip: 'Filtrar por departamento',
                          onPressed: () =>
                              _openDepartmentFilter(summary.departments),
                          icon: const Icon(Icons.filter_alt_outlined),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  StatusFilterChips(
                    selected: filters.status,
                    onChanged: viewModel.selectStatus,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          filters.isActive
                              ? '${items.length} de '
                                    '${summary.trainings.length} treinamentos'
                              : 'Treinamentos',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (canAdd)
                        FilledButton.icon(
                          onPressed: () => showTaskForm(context),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text('Novo'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          if (items.isEmpty)
            SliverToBoxAdapter(
              child: _EmptyState(
                filtering: filters.isActive,
                canAdd: canAdd,
                onClear: _clearFilters,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) => TrainingCard(training: items[index]),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.filtering,
    required this.canAdd,
    required this.onClear,
  });

  final bool filtering;
  final bool canAdd;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 48,
            color: DashboardColors.of(context).textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            switch ((filtering, canAdd)) {
              (true, _) => 'Nenhum treinamento corresponde aos filtros.',
              (_, true) =>
                'Ainda não há treinamentos. Toque em Novo para criar o primeiro.',
              _ =>
                'Nenhum treinamento atribuído a você. Quando receber um, ele '
                    'aparece aqui.',
            },
            textAlign: TextAlign.center,
            style: TextStyle(color: DashboardColors.of(context).textSecondary),
          ),
          if (filtering) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onClear, child: const Text('Limpar filtros')),
          ],
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: DashboardColors.of(context).textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              errorMessageFor(error),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: DashboardColors.of(context).textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
