import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../domain/models/profile.dart';
import '../../../domain/models/theme_preference.dart';
import '../../../routing/routes.dart';
import '../../../utils/result.dart';
import '../../core/error_message.dart';
import '../../core/themes/profile_colors.dart';
import '../../core/user_role_label.dart';
import '../../core/view_model/theme_view_model.dart';
import '../view_model/profile_view_model.dart';

const _primary = Color(0xFF7B61E8);

/// Aba Perfil: dados do usuário logado, com nome, telefone e email editáveis.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Fill the fields whenever a profile arrives, outside of build
    ref.listenManual(profileProvider, (_, next) {
      if (next.value case final profile?) _fill(profile);
    }, fireImmediately: true);
  }

  void _fill(Profile profile) {
    _nameController.text = profile.name;
    _phoneController.text = profile.phone ?? '';
    _emailController.text = profile.email ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final result = await ref
        .read(profileProvider.notifier)
        .save(
          name: _nameController.text,
          email: _emailController.text,
          phone: _phoneController.text,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Ok() => 'Perfil salvo!',
          Error(:final error) => errorMessageFor(error),
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: ProfileColors.of(context).background,
      body: SafeArea(
        child: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorView(
            message: errorMessageFor(error),
            onRetry: () => ref.invalidate(profileProvider),
          ),
          data: (profile) => Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: Text(
                      'Olá, ${profile.firstName}',
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: ProfileColors.of(context).heading,
                      ),
                    ),
                  ),
                  Expanded(child: _buildCard(profile)),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 16,
                child: Center(child: _buildSaveButton()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Barra superior ----------
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          const Icon(Icons.menu_open, color: Color(0xFF8E8BB0), size: 26),
          const SizedBox(width: 6),
          Text(
            'Meu Perfil',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: const Color(0xFF9E9BB8),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Card branco ----------
  Widget _buildCard(Profile profile) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: ProfileColors.of(context).card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAvatar(profile),
            const SizedBox(height: 18),
            _buildNameField(),
            const SizedBox(height: 22),
            _sectionTitle('Informações da Conta'),
            _editableRow(
              'Telefone:',
              _phoneController,
              hint: 'DDD + número',
              keyboard: TextInputType.phone,
            ),
            _editableRow(
              'Email:',
              _emailController,
              hint: 'nome@empresa.com',
              keyboard: TextInputType.emailAddress,
            ),
            _infoRow('Usuário (login):', profile.username),
            const SizedBox(height: 14),
            Center(
              child: OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(Routes.changePassword),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ProfileColors.of(context).navy,
                  side: BorderSide(
                    color: ProfileColors.of(context).navy,
                    width: 1,
                  ),
                  shape: const RoundedRectangleBorder(),
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  'Alterar Senha',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _sectionTitle('Cargo / Função'),
            _infoRow('Usuário do Sistema:', profile.role?.label),
            const SizedBox(height: 14),
            _sectionTitle('Status'),
            _infoRow('Situação:', profile.active ? 'Ativo' : 'Inativo'),
            const SizedBox(height: 14),
            _sectionTitle('Aparência'),
            _buildThemePicker(),
            const SizedBox(height: 24),
            Center(
              child: TextButton.icon(
                onPressed: () => ref.read(profileProvider.notifier).signOut(),
                style: TextButton.styleFrom(
                  foregroundColor: ProfileColors.of(context).navy,
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text('Sair', style: GoogleFonts.poppins(fontSize: 13)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(Profile profile) {
    final initials = profile.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Center(
      child: Container(
        width: 124,
        height: 124,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ProfileColors.of(context).avatarFill,
          border: Border.all(color: ProfileColors.of(context).card, width: 4),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
        ),
        alignment: Alignment.center,
        child: initials.isEmpty
            ? const Icon(Icons.person, size: 80, color: Colors.white)
            : Text(
                initials,
                style: GoogleFonts.poppins(
                  fontSize: 40,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildNameField() {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IntrinsicWidth(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 160),
              child: TextField(
                controller: _nameController,
                enabled: !_saving,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.words,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  color: ProfileColors.of(context).strong,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 4),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: ProfileColors.of(context).strong,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: _primary, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _smallEditIcon(),
          ),
        ],
      ),
    );
  }

  // ---------- Componentes reutilizáveis ----------
  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 15,
              color: ProfileColors.of(context).section,
            ),
          ),
          const SizedBox(height: 2),
          Divider(
            height: 1,
            thickness: 1.2,
            color: ProfileColors.of(context).line,
          ),
        ],
      ),
    );
  }

  Widget _smallEditIcon() {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: ProfileColors.of(context).editBadge,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.edit, size: 8, color: Colors.white),
    );
  }

  Widget _label(String label) {
    return SizedBox(
      width: 105,
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 9.5,
          color: ProfileColors.of(context).label,
        ),
      ),
    );
  }

  Widget _infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _label(label),
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(left: 14, bottom: 2),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: ProfileColors.of(context).line,
                    width: 0.8,
                  ),
                ),
              ),
              child: Text(
                value ?? 'Não Informado',
                style: GoogleFonts.poppins(
                  fontSize: 8.5,
                  color: ProfileColors.of(context).value,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// [_infoRow] with an editable value, keeping the underlined look.
  Widget _editableRow(
    String label,
    TextEditingController controller, {
    required String hint,
    required TextInputType keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _label(label),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: !_saving,
              keyboardType: keyboard,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: ProfileColors.of(context).section,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                hintStyle: GoogleFonts.poppins(
                  fontSize: 9,
                  color: ProfileColors.of(context).hint,
                ),
                contentPadding: const EdgeInsets.only(
                  left: 14,
                  top: 6,
                  bottom: 4,
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: ProfileColors.of(context).line,
                    width: 0.8,
                  ),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: _primary, width: 1.2),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _smallEditIcon(),
          ),
        ],
      ),
    );
  }

  Widget _buildThemePicker() {
    final current = ref.watch(themePreferenceProvider);
    final colors = ProfileColors.of(context);
    return Wrap(
      spacing: 8,
      children: [
        for (final (preference, label) in const [
          (ThemePreference.system, 'Sistema'),
          (ThemePreference.light, 'Claro'),
          (ThemePreference.dark, 'Escuro'),
        ])
          ChoiceChip(
            label: Text(label, style: GoogleFonts.poppins(fontSize: 11)),
            selected: current == preference,
            showCheckmark: false,
            backgroundColor: colors.card,
            selectedColor: _primary,
            labelStyle: TextStyle(
              color: current == preference ? Colors.white : colors.label,
            ),
            side: BorderSide(color: colors.line),
            onSelected: (_) =>
                ref.read(themePreferenceProvider.notifier).select(preference),
          ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return Material(
      color: _primary,
      borderRadius: BorderRadius.circular(30),
      elevation: 6,
      shadowColor: _primary.withValues(alpha: 0.5),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: _saving ? null : _save,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: _saving
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _primary,
                        ),
                      )
                    : const Icon(
                        Icons.download_rounded,
                        size: 16,
                        color: _primary,
                      ),
              ),
              const SizedBox(width: 10),
              Text(
                'Salvar',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(backgroundColor: _primary),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
