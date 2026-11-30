import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/lookups.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/app_theme.dart';
import '../../core/themes/task_colors.dart';
import '../view_model/departments_view_model.dart';

/// Opens the queue form: empty for a new queue, filled when [editing].
Future<void> showDepartmentForm(BuildContext context, {Department? editing}) {
  final theme = AppTheme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => Theme(
      data: theme,
      child: DepartmentFormSheet(editing: editing),
    ),
  );
}

/// A queue's name. Who is in it is set on each person, in Usuários.
class DepartmentFormSheet extends ConsumerStatefulWidget {
  const DepartmentFormSheet({this.editing, super.key});

  final Department? editing;

  @override
  ConsumerState<DepartmentFormSheet> createState() =>
      _DepartmentFormSheetState();
}

class _DepartmentFormSheetState extends ConsumerState<DepartmentFormSheet> {
  late final _name = TextEditingController(text: widget.editing?.name);

  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.editing != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = Department.nameProblem(_name.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await ref
        .read(departmentListProvider.notifier)
        .save(_name.text, id: widget.editing?.id);
    if (!mounted) return;

    switch (result) {
      case Ok():
        Navigator.of(context).pop();
      case Error(:final error):
        setState(() {
          _saving = false;
          _error = errorMessageFor(error);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      // Keeps the focused field above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? 'Editar fila' : 'Adicionar fila',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _name,
              enabled: !_saving,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              maxLength: Department.maxNameLength,
              decoration: const InputDecoration(
                labelText: 'Nome da fila',
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isEditing
                  ? 'O novo nome aparece também nas tarefas desta fila.'
                  : 'Coloque pessoas na fila pelo cadastro de cada usuário.',
              style: text.bodySmall?.copyWith(
                color: TaskColors.of(context).textMuted,
              ),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: TaskColors.purpleHeader,
                minimumSize: const Size.fromHeight(48),
              ),
              child: _saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEditing ? 'Salvar alterações' : 'Criar fila'),
            ),
          ],
        ),
      ),
    );
  }
}
