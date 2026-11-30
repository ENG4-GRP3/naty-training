import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/person.dart';
import '../../../domain/models/user_role.dart';
import '../../../routing/routes.dart';
import '../../core/error_message.dart';
import '../../core/themes/profile_colors.dart';
import '../../core/themes/task_colors.dart';
import '../../core/user_role_label.dart';
import '../view_model/users_view_model.dart';
import 'user_form_sheet.dart';

const _primary = Color(0xFF7B61E8);
const _blue = Color(0xFF4FB3E8);
const _green = Color(0xFF3FBF3F);
const _red = Color(0xFFE5484D);

/// Aba Usuários: everyone in the company, with their role and queues, as on
/// the web. Admins and supervisors add and edit people; only an admin hands
/// out roles and queues. A USER doesn't get this tab (`AppDestination.forRole`).
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final everyone = ref.watch(usersProvider);
    final visible = ref.watch(visibleUsersProvider);
    final filter = ref.watch(usersFilterProvider);
    final role = ref.watch(currentRoleProvider);
    final canManage = role.isPrivileged;
    final people = everyone.value ?? const <Person>[];
    final active = people.where((p) => p.active).length;

    return Scaffold(
      backgroundColor: ProfileColors.of(context).background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Usuários',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: ProfileColors.of(context).heading,
                          ),
                    ),
                  ),
                  // Only an admin manages queues, as they alone hand them out
                  if (role == UserRole.admin)
                    TextButton.icon(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(Routes.departments),
                      style: TextButton.styleFrom(foregroundColor: _primary),
                      icon: const Icon(Icons.groups_outlined),
                      label: const Text('Filas'),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      title: 'Total',
                      value: people.length,
                      color: _blue,
                      icon: Icons.groups_2_outlined,
                      selected: filter.status == UserStatusFilter.all,
                      onTap: () => ref
                          .read(usersFilterProvider.notifier)
                          .toggleStatus(UserStatusFilter.all),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      title: 'Ativos',
                      value: active,
                      color: _green,
                      icon: Icons.check_rounded,
                      selected: filter.status == UserStatusFilter.active,
                      onTap: () => ref
                          .read(usersFilterProvider.notifier)
                          .toggleStatus(UserStatusFilter.active),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      title: 'Inativos',
                      value: people.length - active,
                      color: _red,
                      icon: Icons.priority_high_rounded,
                      selected: filter.status == UserStatusFilter.inactive,
                      onTap: () => ref
                          .read(usersFilterProvider.notifier)
                          .toggleStatus(UserStatusFilter.inactive),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
                decoration: BoxDecoration(
                  color: ProfileColors.of(context).card,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Column(
                  children: [
                    _buildSearchRow(canManage: canManage, query: filter.query),
                    const SizedBox(height: 8),
                    Expanded(
                      child: RefreshIndicator(
                        color: _primary,
                        onRefresh: ref.read(usersProvider.notifier).refresh,
                        child: _buildList(visible, canManage: canManage),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchRow({required bool canManage, required String query}) {
    final viewModel = ref.read(usersFilterProvider.notifier);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: viewModel.search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por nome, email ou telefone',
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
            onPressed: () => showUserForm(context),
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              minimumSize: const Size(0, 48),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Novo'),
          ),
        ],
      ],
    );
  }

  Widget _buildList(
    AsyncValue<List<Person>> visible, {
    required bool canManage,
  }) {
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
        onRetry: ref.read(usersProvider.notifier).refresh,
      ),
      data: (people) => people.isEmpty
          ? message('Nenhum usuário encontrado.')
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: people.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) => _PersonTile(
                person: people[i],
                onTap: canManage
                    ? () => showUserForm(context, editing: people[i])
                    : null,
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final int value;
  final Color color;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Filtrar: $title, $value',
      excludeSemantics: true,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(12),
        elevation: selected ? 4 : 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 88,
            padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? Colors.white : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Text(
                      '$value',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    Icon(icon, size: 22, color: Colors.white),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, this.onTap});

  final Person person;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final contact = [
      if (person.phone case final phone? when phone.isNotEmpty)
        formatPhone(phone),
      if (person.email case final email? when email.isNotEmpty) email,
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: person.active ? _green : Colors.grey,
              child: Text(
                person.name.isEmpty ? '?' : person.name[0].toUpperCase(),
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          person.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: ProfileColors.of(context).heading,
                          ),
                        ),
                      ),
                      _SituationBadge(active: person.active),
                    ],
                  ),
                  if (contact.isNotEmpty)
                    Text(
                      contact,
                      style: TextStyle(
                        fontSize: 12,
                        color: TaskColors.of(context).textMuted,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        person.role?.label ?? '—',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _primary,
                        ),
                      ),
                      for (final queue in person.queues)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: TaskColors.queue(queue.name),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            queue.name,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SituationBadge extends StatelessWidget {
  const _SituationBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: active ? _green : _red,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        active ? 'Ativo' : 'Inativo',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// "(45) 99999-0001" for 11 digits, "(45) 3333-0004" for 10; anything else
/// as it came.
String formatPhone(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 11) {
    return '(${digits.substring(0, 2)}) ${digits.substring(2, 7)}-'
        '${digits.substring(7)}';
  }
  if (digits.length == 10) {
    return '(${digits.substring(0, 2)}) ${digits.substring(2, 6)}-'
        '${digits.substring(6)}';
  }
  return raw;
}
