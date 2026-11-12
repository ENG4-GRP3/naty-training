import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/person.dart';
import '../../../domain/models/user_role.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/app_theme.dart';
import '../../core/themes/task_colors.dart';
import '../../core/user_role_label.dart';
import '../../tasks/view_model/lookups_view_model.dart';
import '../view_model/users_view_model.dart';

/// Opens the user form: empty for a new person, filled when [editing].
Future<void> showUserForm(BuildContext context, {Person? editing}) {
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
      child: UserFormSheet(editing: editing),
    ),
  );
}

/// A person's details, and, for admins, their role and queues: the same
/// form as the web's Usuários page.
class UserFormSheet extends ConsumerStatefulWidget {
  const UserFormSheet({this.editing, super.key});

  final Person? editing;

  @override
  ConsumerState<UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends ConsumerState<UserFormSheet> {
  late final _name = TextEditingController(text: widget.editing?.name);
  late final _email = TextEditingController(text: widget.editing?.email);
  late final _phone = TextEditingController(
    text: widget.editing?.phone?.replaceAll(RegExp(r'\D'), ''),
  );
  final _password = TextEditingController();
  late bool _active = widget.editing?.active ?? true;
  late UserRole _role = widget.editing?.role ?? UserRole.user;
  late final Set<String> _queueIds = {
    for (final queue in widget.editing?.queues ?? const []) queue.id,
  };

  bool _obscurePassword = true;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.editing != null;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save({required bool canGrant}) async {
    final draft = PersonDraft(
      name: _name.text,
      email: _email.text,
      phone: _phone.text,
      active: _active,
      password: _password.text,
      // Only admins may hand these out; anyone else leaves them alone
      role: canGrant ? _role : null,
      queueIds: canGrant ? (_queueIds.toList()..sort()) : null,
    );
    final problem = draft.problemFor(creating: !_isEditing);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await ref
        .read(usersProvider.notifier)
        .save(draft, id: widget.editing?.id);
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

  Future<void> _delete() async {
    final person = widget.editing!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir usuário'),
        content: Text(
          'Deseja excluir o usuário "${person.name}"? Esta ação não pode ser '
          'desfeita.',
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
    if (confirmed != true || !mounted) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final result = await ref.read(usersProvider.notifier).delete(person.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(content: Text('${person.name} foi excluído.')),
        );
      case Error(:final error):
        setState(() {
          _saving = false;
          _error = errorMessageFor(error);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGrant = ref.watch(currentRoleProvider) == UserRole.admin;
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
              _isEditing ? 'Editar usuário' : 'Adicionar usuário',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _name,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nome',
                // The login is the name given at creation
                helperText: _isEditing
                    ? null
                    : 'Também é o nome usado para entrar.',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              enabled: !_saving,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: _isEditing ? 'Nova senha (opcional)' : 'Senha',
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              enabled: !_saving,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              enabled: !_saving,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: const InputDecoration(
                labelText: 'Telefone com DDD',
                hintText: '45999999999',
              ),
            ),
            const SizedBox(height: 20),
            Text('Situação', style: text.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Ativo')),
                ButtonSegment(value: false, label: Text('Inativo')),
              ],
              selected: {_active},
              showSelectedIcon: false,
              onSelectionChanged: _saving
                  ? null
                  : (selection) => setState(() => _active = selection.first),
            ),
            if (canGrant) ...[
              const SizedBox(height: 20),
              DropdownButtonFormField<UserRole>(
                initialValue: _role,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Perfil'),
                items: [
                  for (final role in UserRole.values)
                    DropdownMenuItem(value: role, child: Text(role.label)),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _role = value ?? UserRole.user),
              ),
              const SizedBox(height: 20),
              Text('Filas', style: text.titleSmall),
              const SizedBox(height: 8),
              _buildQueues(),
              const SizedBox(height: 4),
              Text(
                'Tarefas atribuídas a uma fila chegam a todos os seus membros.',
                style: text.bodySmall?.copyWith(
                  color: TaskColors.of(context).textMuted,
                ),
              ),
            ],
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
              onPressed: _saving ? null : () => _save(canGrant: canGrant),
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
                  : Text(_isEditing ? 'Salvar alterações' : 'Criar usuário'),
            ),
            if (_isEditing) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _saving ? null : _delete,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Excluir usuário'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQueues() {
    final queues = ref.watch(departmentsProvider);
    return queues.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, _) => Row(
        children: [
          const Expanded(child: Text('Não foi possível carregar as filas.')),
          TextButton(
            onPressed: () => ref.invalidate(departmentsProvider),
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
      data: (list) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final queue in list)
            FilterChip(
              label: Text(queue.name),
              selected: _queueIds.contains(queue.id),
              selectedColor: TaskColors.queue(queue.name).withAlpha(60),
              onSelected: _saving
                  ? null
                  : (selected) => setState(() {
                      selected
                          ? _queueIds.add(queue.id)
                          : _queueIds.remove(queue.id);
                    }),
            ),
        ],
      ),
    );
  }
}
