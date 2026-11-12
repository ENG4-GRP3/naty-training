import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/themes/task_colors.dart';
import '../view_model/lookups_view_model.dart';
import '../view_model/task_board_view_model.dart';
import 'task_card.dart';

/// The Filtrar sheet. Returns the new filters, or `null` if dismissed.
Future<TaskFilters?> showTaskFilterSheet(
  BuildContext context, {
  required TaskFilters current,
}) {
  return showModalBottomSheet<TaskFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _TaskFilterSheet(current: current),
  );
}

class _TaskFilterSheet extends ConsumerStatefulWidget {
  const _TaskFilterSheet({required this.current});

  final TaskFilters current;

  @override
  ConsumerState<_TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends ConsumerState<_TaskFilterSheet> {
  late final _query = TextEditingController(text: widget.current.query);
  late String? _businessId = widget.current.businessId;
  late DateTimeRange? _range =
      widget.current.from == null && widget.current.to == null
      ? null
      : DateTimeRange(
          start: widget.current.from ?? widget.current.to!,
          end: widget.current.to ?? widget.current.from!,
        );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year + 1, 12, 31),
      initialDateRange: _range,
      helpText: 'Criadas entre',
    );
    if (picked != null) setState(() => _range = picked);
  }

  void _apply() {
    final businesses = ref.read(businessesProvider).value ?? const [];
    Navigator.pop(
      context,
      TaskFilters(
        query: _query.text,
        businessId: _businessId,
        businessName: businesses
            .where((b) => b.id == _businessId)
            .firstOrNull
            ?.name,
        from: _range?.start,
        to: _range?.end,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final businesses = ref.watch(businessesProvider);
    final range = _range;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Filtrar tarefas',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _apply(),
              decoration: const InputDecoration(
                labelText: 'Buscar por tarefa, empresa ou responsável',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _businessId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Empresa'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Todas')),
                for (final business in businesses.value ?? const [])
                  DropdownMenuItem(
                    value: business.id,
                    child: Text(business.name),
                  ),
              ],
              onChanged: (value) => setState(() => _businessId = value),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.date_range_rounded,
                  color: TaskColors.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    range == null
                        ? 'Qualquer data de criação'
                        : 'Criadas de ${formatTaskDate(range.start)} '
                              'a ${formatTaskDate(range.end)}',
                  ),
                ),
                if (range != null)
                  IconButton(
                    tooltip: 'Remover período',
                    onPressed: () => setState(() => _range = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
                TextButton(
                  onPressed: _pickRange,
                  child: const Text('Escolher'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pop(context, const TaskFilters()),
                    child: const Text('Limpar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _apply,
                    style: FilledButton.styleFrom(
                      backgroundColor: TaskColors.purpleHeader,
                    ),
                    child: const Text('Aplicar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
