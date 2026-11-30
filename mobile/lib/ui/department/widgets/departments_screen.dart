import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/profile_colors.dart';
import '../../core/themes/task_colors.dart';
import '../view_model/departments_view_model.dart';
import 'department_form_sheet.dart';

const _primary = Color(0xFF7B61E8);

/// Filas: the queues tasks are assigned to and people belong to, with a search
/// and how much each one is used.
///
/// Only whoever [departmentCanManageProvider] allows adds, renames (tap the
/// row) and deletes (the bin) queues, and the server enforces the same.
class DepartmentsScreen extends ConsumerStatefulWidget {
  const DepartmentsScreen({super.key});

  @override
  ConsumerState<DepartmentsScreen> createState() => _DepartmentsScreenState();
}

class _DepartmentsScreenState extends ConsumerState<DepartmentsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<bool> _confirmDelete(Department department) async {
    final members =
        ref.read(departmentUsageProvider)?[department.id]?.members ?? 0;
    final leaving = switch (members) {
      0 => '',
      1 => ' 1 pessoa deixará de fazer parte dela.',
      _ => ' $members pessoas deixarão de fazer parte dela.',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir fila'),
        content: Text(
          'Deseja excluir a fila "${department.name}"?$leaving Esta ação não '
          'pode ser desfeita.',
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

  /// The queue leaves the list at once; if the server refuses (it does while
  /// tasks are assigned to it) it comes back with the reason.
  Future<void> _delete(Department department) async {
    if (!await _confirmDelete(department) || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(departmentListProvider.notifier)
        .delete(department.id);

    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Ok() => 'A fila ${department.name} foi excluída.',
          Error(:final error) => errorMessageFor(error),
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final visible = ref.watch(visibleDepartmentsProvider);
    final query = ref.watch(departmentQueryProvider);
    final canManage = ref.watch(departmentCanManageProvider);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        foregroundColor: colors.heading,
        scrolledUnderElevation: 0,
        title: Text(
          'Filas',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.heading,
          ),
        ),
      ),
      body: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 4, 14, 0),
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              _buildSearchRow(canManage: canManage, query: query),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  color: _primary,
                  onRefresh: ref.read(departmentListProvider.notifier).refresh,
                  child: _buildList(visible, canManage: canManage),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchRow({required bool canManage, required String query}) {
    final viewModel = ref.read(departmentQueryProvider.notifier);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: viewModel.search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por nome',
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
            onPressed: () => showDepartmentForm(context),
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              minimumSize: const Size(0, 48),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Nova'),
          ),
        ],
      ],
    );
  }

  Widget _buildList(
    AsyncValue<List<Department>> visible, {
    required bool canManage,
  }) {
    final usage = ref.watch(departmentUsageProvider);

    Widget message(String text, {VoidCallback? onRetry}) => ListView(
      // Pull-to-refresh must work on a short list too
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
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
      ],
    );

    return visible.when(
      skipLoadingOnRefresh: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => message(
        errorMessageFor(error),
        onRetry: ref.read(departmentListProvider.notifier).refresh,
      ),
      data: (departments) {
        if (departments.isEmpty) {
          return message(
            ref.read(departmentQueryProvider).trim().isEmpty
                ? 'Nenhuma fila cadastrada.'
                : 'Nenhuma fila encontrada.',
          );
        }
        return ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: departments.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final department = departments[i];
            return _DepartmentTile(
              department: department,
              usage: usage == null
                  ? null
                  : usage[department.id] ?? const DepartmentUsage(),
              onTap: canManage
                  ? () => showDepartmentForm(context, editing: department)
                  : null,
              onDelete: canManage ? () => _delete(department) : null,
            );
          },
        );
      },
    );
  }
}

class _DepartmentTile extends StatelessWidget {
  const _DepartmentTile({
    required this.department,
    this.usage,
    this.onTap,
    this.onDelete,
  });

  final Department department;

  /// Null while it isn't known.
  final DepartmentUsage? usage;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      onTap: onTap,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: TaskColors.queue(department.name),
        child: const Icon(Icons.groups_outlined, color: Colors.white, size: 20),
      ),
      title: Text(
        department.name,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: ProfileColors.of(context).heading,
        ),
      ),
      subtitle: usage == null
          ? null
          : Text(
              usage!.label,
              style: TextStyle(
                fontSize: 12,
                color: TaskColors.of(context).textMuted,
              ),
            ),
      trailing: onDelete == null
          ? null
          : IconButton(
              tooltip: 'Excluir ${department.name}',
              onPressed: onDelete,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
    );
  }
}
