import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/themes/task_colors.dart';
import '../../core/themes/task_icons.dart';
import '../../core/ui/inset_surface.dart';
import '../../core/ui/raised_surface.dart';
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
    backgroundColor: TaskColors.of(context).cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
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
    final businesses = ref.watch(businessesProvider).value ?? const [];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            const _SectionLabel('Empresa'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'Todas',
                  selected: _businessId == null,
                  onTap: () => setState(() => _businessId = null),
                ),
                for (final business in businesses)
                  _FilterChip(
                    label: business.name,
                    selected: _businessId == business.id,
                    onTap: () => setState(() => _businessId = business.id),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const _SectionLabel('Criadas entre'),
            _buildRange(),
            const SizedBox(height: 14),
            const _SectionLabel('Nome'),
            InsetSurface(
              color: TaskColors.of(context).box,
              borderRadius: BorderRadius.circular(10),
              child: TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _apply(),
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Buscar por tarefa, empresa ou responsável',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: TaskColors.of(context).textMuted,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _SheetButton(
                    label: 'Limpar',
                    onTap: () => Navigator.pop(context, const TaskFilters()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SheetButton(
                    label: 'Aplicar',
                    onTap: _apply,
                    isPrimary: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        SvgPicture.asset(
          TaskIcons.filter,
          width: 18,
          height: 18,
          colorFilter: TaskColors.of(context).iconFilter,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Filtrar tarefas',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: TaskColors.of(context).textDark,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Fechar',
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.close_rounded,
            color: TaskColors.of(context).textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildRange() {
    final range = _range;
    return InsetSurface(
      color: TaskColors.of(context).box,
      borderRadius: BorderRadius.circular(10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _pickRange,
          child: Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Row(
              children: [
                SvgPicture.asset(TaskIcons.calendar, width: 14, height: 14),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    range == null
                        ? 'Qualquer data de criação'
                        : '${formatTaskDate(range.start)} a '
                              '${formatTaskDate(range.end)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: range == null
                          ? TaskColors.of(context).textMuted
                          : TaskColors.of(context).textDark,
                    ),
                  ),
                ),
                // Same height with or without the clear button
                if (range == null)
                  const SizedBox(height: 44)
                else
                  IconButton(
                    tooltip: 'Remover período',
                    onPressed: () => setState(() => _range = null),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: TaskColors.of(context).textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: TaskColors.of(context).textMuted,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Selected chips get the purple and the inner shadow of the queue chips;
/// the others are white with a border.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: selected ? Colors.white : TaskColors.of(context).textDark,
        ),
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: selected
          ? InsetSurface(
              color: TaskColors.purpleHeader,
              borderRadius: BorderRadius.circular(20),
              offsetY: 1,
              blurRadius: 2,
              child: text,
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: TaskColors.of(context).borderSubtle),
              ),
              child: text,
            ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isPrimary ? Colors.white : TaskColors.of(context).textDark,
          ),
        ),
      ),
    );

    if (!isPrimary) {
      return RaisedSurface(
        child: Material(
          color: Colors.transparent,
          child: InkWell(onTap: onTap, child: content),
        ),
      );
    }
    return Material(
      color: TaskColors.purpleHeader,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: content,
      ),
    );
  }
}
