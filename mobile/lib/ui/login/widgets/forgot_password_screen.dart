import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../routing/routes.dart';
import '../../core/themes/profile_colors.dart';
import '../view_model/forgot_password_view_model.dart';

const _primary = Color(0xFF7B61E8);

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit(ForgotPasswordState state) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final viewModel = ref.read(forgotPasswordViewModelProvider.notifier);
    switch (state.step) {
      case ForgotPasswordStep.email:
        await viewModel.requestCode(_emailController.text);
      case ForgotPasswordStep.code:
        await viewModel.verifyCode(_codeController.text);
      case ForgotPasswordStep.newPassword:
        await viewModel.resetPassword(
          password: _passwordController.text,
          confirmPassword: _confirmPasswordController.text,
        );
      case ForgotPasswordStep.complete:
        _returnToLogin();
    }
  }

  Future<void> _back(ForgotPasswordState state) async {
    if (state.step == ForgotPasswordStep.email) {
      final navigator = Navigator.of(context);
      final didPop = await navigator.maybePop();
      if (!didPop && mounted) {
        navigator.pushNamedAndRemoveUntil(Routes.login, (_) => false);
      }
      return;
    }
    ref.read(forgotPasswordViewModelProvider.notifier).back();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(forgotPasswordViewModelProvider);
    final colors = ProfileColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(state, colors),
              Expanded(
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
                    child: _buildContent(state),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(ForgotPasswordState state, ProfileColors colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 12, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Voltar',
            color: colors.backLink,
            onPressed: () => _back(state),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Text(
            'Recuperar senha',
            style: TextStyle(
              color: colors.backLink,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _returnToLogin() {
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.login, (_) => false);
  }

  Widget _buildContent(ForgotPasswordState state) {
    if (state.step == ForgotPasswordStep.complete) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.check_circle_outline, color: _primary, size: 52),
          const SizedBox(height: 16),
          const Text(
            'Senha redefinida com sucesso.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 28),
          _actionButton('Voltar para entrar', _returnToLogin),
        ],
      );
    }

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(switch (state.step) {
            ForgotPasswordStep.email =>
              'Informe o e-mail cadastrado para receber um código de recuperação.',
            ForgotPasswordStep.code =>
              'Digite o código de 6 dígitos enviado para ${state.email}.',
            ForgotPasswordStep.newPassword =>
              'Defina uma nova senha para sua conta.',
            ForgotPasswordStep.complete => '',
          }, style: const TextStyle(fontSize: 14, height: 1.5)),
          const SizedBox(height: 28),
          if (state.step == ForgotPasswordStep.email) ...[
            _label('E-mail'),
            _field(
              controller: _emailController,
              hint: 'Digite seu e-mail',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              validator: _validateEmail,
              onSubmitted: (_) => _submit(state),
            ),
          ],
          if (state.step == ForgotPasswordStep.code) ...[
            _label('Código de recuperação'),
            _field(
              controller: _codeController,
              hint: 'Digite o código recebido',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              validator: (value) => value == null || value.length != 6
                  ? 'Informe o código de 6 dígitos'
                  : null,
              onSubmitted: (_) => _submit(state),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: state.isSubmitting
                    ? null
                    : () => ref
                          .read(forgotPasswordViewModelProvider.notifier)
                          .requestCode(state.email),
                child: const Text('Reenviar código'),
              ),
            ),
          ],
          if (state.step == ForgotPasswordStep.newPassword) ...[
            _label('Nova senha'),
            _field(
              controller: _passwordController,
              hint: 'Mínimo de 8 caracteres',
              obscureText: _hidePassword,
              textInputAction: TextInputAction.next,
              suffixIcon: IconButton(
                tooltip: _hidePassword ? 'Mostrar senha' : 'Ocultar senha',
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                icon: Icon(
                  _hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
              validator: (value) => value == null || value.length < 8
                  ? 'A senha deve ter pelo menos 8 caracteres'
                  : null,
            ),
            const SizedBox(height: 20),
            _label('Confirmar nova senha'),
            _field(
              controller: _confirmPasswordController,
              hint: 'Repita a nova senha',
              obscureText: _hideConfirmPassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(state),
              suffixIcon: IconButton(
                tooltip: _hideConfirmPassword
                    ? 'Mostrar senha'
                    : 'Ocultar senha',
                onPressed: () => setState(
                  () => _hideConfirmPassword = !_hideConfirmPassword,
                ),
                icon: Icon(
                  _hideConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
              validator: (value) => value != _passwordController.text
                  ? 'As senhas não coincidem'
                  : null,
            ),
          ],
          if (state.infoMessage case final message?) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: const TextStyle(color: Colors.green, fontSize: 13),
              ),
            ),
          ],
          if (state.errorMessage case final message?) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ),
          ],
          const SizedBox(height: 32),
          _actionButton(
            switch (state.step) {
              ForgotPasswordStep.email => 'Enviar código',
              ForgotPasswordStep.code => 'Verificar código',
              ForgotPasswordStep.newPassword => 'Redefinir senha',
              ForgotPasswordStep.complete => '',
            },
            () => _submit(state),
            loading: state.isSubmitting,
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
    ),
  );

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required TextInputAction textInputAction,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    ValueChanged<String>? onSubmitted,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: ProfileColors.of(context).fieldBorder),
    );
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      obscureText: obscureText,
      enabled: !ref.watch(forgotPasswordViewModelProvider).isSubmitting,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: border,
        enabledBorder: border,
      ),
    );
  }

  String? _validateEmail(String? value) {
    if (value == null ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
      return 'Informe um e-mail válido';
    }
    return null;
  }

  Widget _actionButton(
    String label,
    VoidCallback onPressed, {
    bool loading = false,
  }) {
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: loading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}
