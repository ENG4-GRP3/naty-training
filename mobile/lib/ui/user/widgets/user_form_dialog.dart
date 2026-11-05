// Caminho sugerido: lib/ui/users/widgets/user_form_dialog.dart
// Requer: google_fonts

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const _primary = Color(0xFF7B61E8);
const _green = Color(0xFF3FBF3F);
const _red = Color(0xFFE5484D);

/// Dados devolvidos pelo formulário ao salvar.
class UserFormData {
  UserFormData({
    required this.name,
    required this.phone,
    required this.email,
    required this.accessLevel,
    this.company,
    this.queue,
    this.password,
  });

  final String name;
  final String phone;
  final String email;
  final String accessLevel;
  final String? company;
  final String? queue;
  final String? password;
}

/// Abre o formulário. Retorna [UserFormData] se o usuário salvar, ou null.
Future<UserFormData?> showUserFormDialog(BuildContext context) {
  return showDialog<UserFormData>(
    context: context,
    barrierColor: Colors.black45,
    builder: (_) => const UserFormDialog(),
  );
}

class UserFormDialog extends StatefulWidget {
  const UserFormDialog({super.key});

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  String? _accessLevel;
  String? _company;
  String? _queue;

  // TODO: trocar por dados reais vindos da API
  final _accessLevels = const ['Administrador', 'Gerente', 'Atendente'];
  final _companies = const ['Empresa A', 'Empresa B'];
  final _queues = const ['Fila 1', 'Fila 2'];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      UserFormData(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        accessLevel: _accessLevel!,
        company: _company,
        queue: _queue,
        password: _password.text.isEmpty ? null : _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [_buildHeader(), const SizedBox(height: 4), _buildBody()],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xFF4FA8E8), _primary]),
            ),
            child: const Icon(Icons.star, size: 14, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Text(
            'Usuário',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: _save,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _green, width: 1.2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.save_alt, size: 12, color: _green),
                  const SizedBox(width: 4),
                  Text(
                    'Salvar',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      color: _green,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _red, width: 1.4),
              ),
              child: const Icon(Icons.close, size: 12, color: _red),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _avatar(),
            const SizedBox(height: 18),
            _textField(_name, 'Nome', required: true),
            _textField(
              _phone,
              'Telefone',
              required: true,
              keyboard: TextInputType.phone,
            ),
            _textField(
              _email,
              'Email',
              required: true,
              keyboard: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Obrigatório';
                if (!v.contains('@')) return 'Email inválido';
                return null;
              },
            ),
            _dropdown(
              'Nível de Acesso',
              _accessLevels,
              _accessLevel,
              (v) => setState(() => _accessLevel = v),
              required: true,
            ),
            _dropdown(
              'Empresa',
              _companies,
              _company,
              (v) => setState(() => _company = v),
              onEdit: () {},
              onAdd: () {},
            ),
            _dropdown(
              'Fila',
              _queues,
              _queue,
              (v) => setState(() => _queue = v),
              onEdit: () {},
              onAdd: () {},
            ),
            _textField(
              _password,
              'Senha',
              obscure: true,
              required: true,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Obrigatório';
                if (v.length < 8) return 'Mínimo 8 caracteres';
                return null;
              },
            ),
            _textField(
              _confirm,
              'Confirmar Senha',
              obscure: true,
              required: true,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Obrigatório';
                if (v != _password.text) return 'As senhas não coincidem';
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar() {
    return SizedBox(
      width: 74,
      height: 74,
      child: Stack(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 6),
              ],
            ),
            child: const ClipOval(
              child: ColoredBox(
                color: Color(0xFFD9D6F5),
                // Para foto: Image.network(url, fit: BoxFit.cover)
                child: Icon(Icons.person, size: 46, color: Colors.white),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: GestureDetector(
              onTap: () {}, // TODO: escolher foto
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF3A3A4A),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(Icons.edit, size: 10, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- campos ----------
  Widget _fieldShell({required Widget child}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: child,
      ),
    );
  }

  InputDecoration _decoration(String hint, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(
        fontSize: 11,
        color: const Color(0xFF8A8A98),
      ),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      suffixIcon: suffix,
      suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _primary, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _red, width: 1.2),
      ),
      errorStyle: GoogleFonts.poppins(fontSize: 8),
    );
  }

  Widget _requiredMark() => const Padding(
    padding: EdgeInsets.only(right: 10),
    child: Icon(Icons.add_circle_outline, size: 12, color: _red),
  );

  Widget _textField(
    TextEditingController controller,
    String hint, {
    bool required = false,
    bool obscure = false,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return _fieldShell(
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        style: GoogleFonts.poppins(fontSize: 11),
        decoration: _decoration(
          hint,
          suffix: required ? _requiredMark() : null,
        ),
        validator:
            validator ??
            (required
                ? (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null
                : null),
      ),
    );
  }

  Widget _dropdown(
    String hint,
    List<String> items,
    String? value,
    ValueChanged<String?> onChanged, {
    bool required = false,
    VoidCallback? onEdit,
    VoidCallback? onAdd,
  }) {
    return _fieldShell(
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        icon: const SizedBox.shrink(),
        style: GoogleFonts.poppins(fontSize: 11, color: Colors.black87),
        decoration: _decoration(
          hint,
          suffix: Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onEdit != null)
                  InkWell(
                    onTap: onEdit,
                    child: const Icon(
                      Icons.edit_note,
                      size: 14,
                      color: Color(0xFF555566),
                    ),
                  ),
                if (onEdit != null) const SizedBox(width: 6),
                InkWell(
                  onTap: onAdd,
                  child: Icon(
                    required
                        ? Icons.keyboard_arrow_down
                        : Icons.add_circle_outline,
                    size: 14,
                    color: required ? const Color(0xFF555566) : _red,
                  ),
                ),
              ],
            ),
          ),
        ),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
        validator: required ? (v) => v == null ? 'Obrigatório' : null : null,
      ),
    );
  }
}
