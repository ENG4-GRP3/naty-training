// Caminho sugerido: lib/ui/users/widgets/users_screen.dart
// Requer: google_fonts
// Depende de: user_form_dialog.dart (mesma pasta)

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'user_form_dialog.dart';

const _bgColor = Color(0xFFE6E3FF);
const _primary = Color(0xFF7B61E8);
const _blue = Color(0xFF4FB3E8);
const _green = Color(0xFF3FBF3F);
const _red = Color(0xFFE5484D);

/// Modelo simples só para a tela.
/// TODO: substituir por um modelo em lib/domain/models/.
class AppUser {
  AppUser({
    required this.name,
    this.phone,
    this.email,
    required this.role,
    required this.active,
  });

  final String name;
  final String? phone;
  final String? email;
  final String role;
  final bool active;
}

enum _StatusFilter { all, active, inactive }

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _searchController = TextEditingController();
  _StatusFilter _filter = _StatusFilter.all;
  String _query = '';

  // TODO: trocar por dados reais (ViewModel / repositório)
  final List<AppUser> _users = [
    AppUser(name: 'Natália', role: 'Administrador', active: true),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _total => _users.length;
  int get _activeCount => _users.where((u) => u.active).length;
  int get _inactiveCount => _total - _activeCount;

  List<AppUser> get _visible {
    return _users.where((u) {
      final matchesStatus = switch (_filter) {
        _StatusFilter.all => true,
        _StatusFilter.active => u.active,
        _StatusFilter.inactive => !u.active,
      };
      final matchesQuery =
          _query.isEmpty || u.name.toLowerCase().contains(_query.toLowerCase());
      return matchesStatus && matchesQuery;
    }).toList();
  }

  Future<void> _newUser() async {
    final data = await showUserFormDialog(context);
    if (data == null) return;
    // TODO: enviar para a API; aqui só adiciona na lista local
    setState(() {
      _users.add(
        AppUser(
          name: data.name,
          phone: data.phone,
          email: data.email,
          role: data.accessLevel,
          active: true,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopBar(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Text(
                'Olá, Natália',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF3A3A4A),
                ),
              ),
            ),
            _buildStatCards(),
            const SizedBox(height: 18),
            Expanded(child: _buildListCard()),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          const Icon(Icons.menu_open, color: Color(0xFF8E8BB0), size: 26),
          const SizedBox(width: 6),
          Text(
            'Usuários',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: const Color(0xFF9E9BB8),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- cards de resumo ----------
  Widget _buildStatCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              title: 'Total de Usuários',
              value: _total,
              color: _blue,
              icon: Icons.groups_2_outlined,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              title: 'Ativos',
              value: _activeCount,
              color: _green,
              icon: Icons.check_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              title: 'Inativos',
              value: _inactiveCount,
              color: _red,
              icon: Icons.priority_high_rounded,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- card da lista ----------
  Widget _buildListCard() {
    final users = _visible;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          _buildSearchRow(),
          const SizedBox(height: 10),
          _buildFilterChips(),
          const SizedBox(height: 6),
          _buildTableHeader(),
          const Divider(height: 1),
          Expanded(
            child: users.isEmpty
                ? Center(
                    child: Text(
                      'Nenhum usuário encontrado',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.black45,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: users.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) => _UserRow(user: users[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchRow() {
    return Row(
      children: [
        Expanded(
          child: _shadowBox(
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              style: GoogleFonts.poppins(fontSize: 10),
              decoration: InputDecoration(
                hintText: 'Search',
                hintStyle: GoogleFonts.poppins(
                  fontSize: 10,
                  color: const Color(0xFFB0B0BC),
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 14,
                  color: Color(0xFFB0B0BC),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 30,
                  minHeight: 0,
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: InputBorder.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () {}, // TODO: abrir filtros avançados
          child: _shadowBox(
            child: const Padding(
              padding: EdgeInsets.all(7),
              child: Icon(
                Icons.filter_alt_outlined,
                size: 16,
                color: Color(0xFF3A3A4A),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: _newUser,
          child: _shadowBox(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    'Novo',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _shadowBox({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildFilterChips() {
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        spacing: 4,
        children: [
          _chip('All', _primary, _StatusFilter.all),
          _chip('Ativo', _green, _StatusFilter.active),
          _chip('Inativo', _red, _StatusFilter.inactive),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color, _StatusFilter value) {
    final selected = _filter == value;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _filter = value),
      child: Opacity(
        opacity: selected ? 1 : 0.55,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(fontSize: 7, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildTableHeader() {
    final style = GoogleFonts.poppins(
      fontSize: 8,
      fontWeight: FontWeight.w600,
      color: Colors.black87,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Center(child: Text('USUÁRIO', style: style)),
          ),
          Expanded(
            flex: 4,
            child: Center(child: Text('CONTATO', style: style)),
          ),
          Expanded(
            flex: 4,
            child: Center(child: Text('CARGO', style: style)),
          ),
          Expanded(
            flex: 3,
            child: Center(child: Text('SITUAÇÃO', style: style)),
          ),
        ],
      ),
    );
  }
}

// ---------- widgets auxiliares ----------

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String title;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 88,
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 2,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$value',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(icon, size: 18, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final small = GoogleFonts.poppins(fontSize: 7.5, color: Colors.black54);
    return InkWell(
      onTap: () {}, // TODO: abrir edição do usuário
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 7,
                    backgroundColor: _green,
                    child: Text(
                      user.name[0],
                      style: const TextStyle(fontSize: 7, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      user.name,
                      overflow: TextOverflow.ellipsis,
                      style: small,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Text(
                '${user.phone ?? 'Sem Telefone'}\n${user.email ?? 'Sem email'}',
                textAlign: TextAlign.center,
                style: small,
              ),
            ),
            Expanded(
              flex: 4,
              child: Text(user.role, textAlign: TextAlign.center, style: small),
            ),
            Expanded(
              flex: 3,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: user.active ? _green : _red,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: (user.active ? _green : _red).withValues(
                          alpha: 0.5,
                        ),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Text(
                    user.active ? 'Ativo' : 'Inativo',
                    style: GoogleFonts.poppins(
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
