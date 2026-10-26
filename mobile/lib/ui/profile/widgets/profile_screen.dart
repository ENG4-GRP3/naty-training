// pubspec.yaml -> dependencies:
//   google_fonts: ^6.2.1
//
// Uso: MaterialApp(home: const MeuPerfilPage())

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'change_password_screen.dart';

const _bgColor = Color(0xFFE6E3FF);
const _primary = Color(0xFF7B61E8);
const _navy = Color(0xFF1B1464);
const _lineColor = Color(0xFF8A8A8A);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nomeController = TextEditingController(text: 'Natália Hang');

  // Dados de exemplo (troque pelos dados reais da API)
  final String? telefone = null;
  final String? email = null;
  final String? cpf = null;
  final String? idConta = null;
  final String? dataCadastro = null;
  final String googleNome = 'Natália Hang';
  final String cargoUsuario = 'Administrador';
  final String departamento = 'N/A';
  final String situacao = 'Ativo';

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBar(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Text(
                    'Olá, Natália',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF3A3A4A),
                    ),
                  ),
                ),
                Expanded(child: _buildCard()),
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
  Widget _buildCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAvatar(),
            const SizedBox(height: 18),
            _buildNameField(),
            const SizedBox(height: 22),
            _sectionTitle('Informações da Conta'),
            _infoRow('Telefone:', telefone, trailing: _smallEditIcon()),
            _infoRow('Email:', email, trailing: _smallEditIcon()),
            _infoRow('CPF:', cpf),
            _infoRow('Id da Conta:', idConta),
            _infoRow('Data de Cadastro:', dataCadastro),
            _googleRow(),
            const SizedBox(height: 14),
            Center(
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  foregroundColor: _navy,
                  side: const BorderSide(color: _navy, width: 1),
                  shape: const RoundedRectangleBorder(),
                  minimumSize: const Size(0, 22),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  'Alterar Senha',
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _sectionTitle('Cargo / Função'),
            _infoRow('Usuário do Sistema:', cargoUsuario),
            _infoRow('Departamento', departamento),
            const SizedBox(height: 14),
            _sectionTitle('Status'),
            _infoRow('Situação:', situacao),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return Center(
      child: SizedBox(
        width: 130,
        height: 130,
        child: Stack(
          children: [
            Container(
              width: 124,
              height: 124,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 8),
                ],
              ),
              child: const ClipOval(
                child: ColoredBox(
                  color: Color(0xFFD9D6F5),
                  // Para usar foto: Image.network(url, fit: BoxFit.cover)
                  child: Icon(Icons.person, size: 80, color: Colors.white),
                ),
              ),
            ),
            Positioned(
              right: 4,
              bottom: 4,
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3A3A4A),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.edit, size: 14, color: Colors.white),
                ),
              ),
            ),
          ],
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
                controller: _nomeController,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  color: const Color(0xFF2E2E3A),
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 4),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF2E2E3A), width: 1.5),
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
              color: const Color(0xFF555566),
            ),
          ),
          const SizedBox(height: 2),
          const Divider(height: 1, thickness: 1.2, color: _lineColor),
        ],
      ),
    );
  }

  Widget _smallEditIcon() {
    return Container(
      width: 14,
      height: 14,
      decoration: const BoxDecoration(
        color: Color(0xFF3A3A4A),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.edit, size: 8, color: Colors.white),
    );
  }

  Widget _infoRow(String label, String? value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 9.5,
                color: const Color(0xFF333344),
              ),
            ),
          ),
          Expanded(child: _underlinedValue(value ?? 'Não Informado')),
          if (trailing != null) ...[const SizedBox(width: 4), trailing],
        ],
      ),
    );
  }

  Widget _underlinedValue(String text) {
    return Container(
      padding: const EdgeInsets.only(left: 14, bottom: 2),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _lineColor, width: 0.8)),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 8.5,
          color: const Color(0xFF777788),
        ),
      ),
    );
  }

  Widget _googleRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 45,
            child: Text(
              'Google:',
              style: GoogleFonts.poppins(
                fontSize: 9.5,
                color: const Color(0xFF333344),
              ),
            ),
          ),
          const CircleAvatar(
            radius: 8,
            backgroundColor: Color(0xFFD9D6F5),
            child: Icon(Icons.person, size: 10, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Expanded(child: _underlinedValue(googleNome)),
          const SizedBox(width: 12),
          InkWell(
            onTap: () {
              Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ChangePasswordScreen(),
),
  );},
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: _navy, width: 1),
              ),
              child: Text(
                'Desconectar',
                style: GoogleFonts.poppins(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                  color: _navy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return Material(
      color: _primary,
      borderRadius: BorderRadius.circular(30),
      elevation: 6,
      shadowColor: _primary.withOpacity(0.5),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () {
          // TODO: salvar alterações
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Perfil salvo!')),
          );
        },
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
                child: const Icon(Icons.download_rounded,
                    size: 16, color: _primary),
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