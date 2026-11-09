import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_images.dart';
import '../../core/themes/login_colors.dart';
import '../../core/ui/raised_surface.dart';
import '../view_model/login_state.dart';
import '../view_model/login_view_model.dart';

/// Sign-in screen, laid out like the web frontend's `login-form.tsx` at
/// phone width: logo on top, the form in a purple panel below.
///
/// A successful sign-in replaces the whole stack with the dashboard, so Back
/// from there leaves the app instead of returning here.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  static const routeName = Routes.login;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final signedIn = await ref
        .read(loginViewModelProvider.notifier)
        .signIn(
          username: _usernameController.text,
          password: _passwordController.text,
        );
    if (!signedIn || !mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(Routes.dashboard, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginViewModelProvider);

    // Dark gradient and no AppBar: ask for light status bar icons
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: LoginColors.background,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LoginColors.backgroundGradient,
          ),
          child: SafeArea(
            child: LayoutBuilder(
              // Centred when it fits, scrollable once the keyboard is up
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              AppImages.logo,
                              width: 200,
                              semanticLabel: 'Secretária Naty',
                            ),
                            const SizedBox(height: 24),
                            _buildPanel(state),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(LoginState state) {
    final enabled = !state.isSubmitting;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
      decoration: BoxDecoration(
        gradient: LoginColors.panelGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 8),
            blurRadius: 24,
          ),
        ],
      ),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Seja Bem Vindo!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),
            _LoginField(
              controller: _usernameController,
              hint: 'Usuário',
              enabled: enabled,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 24),
            _LoginField(
              controller: _passwordController,
              hint: 'Senha',
              enabled: enabled,
              obscureText: _obscurePassword,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                color: LoginColors.inputText,
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            if (state.errorMessage case final message?) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: const TextStyle(
                    color: LoginColors.error,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            const _GoogleSignInButton(),
            const SizedBox(height: 12),
            _SubmitButton(loading: state.isSubmitting, onPressed: _submit),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 12,
                    decoration: TextDecoration.underline,
                  ),
                ),
                child: const Text('Esqueci a minha senha'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleSignInButton extends StatelessWidget {
  const _GoogleSignInButton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Entrar com o Google',
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {},
          child: SizedBox(
            height: 42,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/icons/google_logo.svg',
                  width: 20,
                  height: 20,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 10),
                const Text(
                  'Entrar com o Google',
                  style: TextStyle(
                    color: Color(0xFF3C4043),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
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

/// White input with the web's drop + inset shadow.
class _LoginField extends StatelessWidget {
  const _LoginField({
    required this.controller,
    required this.hint,
    required this.enabled,
    required this.autofillHints,
    required this.textInputAction,
    this.obscureText = false,
    this.onSubmitted,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final List<String> autofillHints;
  final TextInputAction textInputAction;
  final bool obscureText;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  static final _radius = BorderRadius.circular(16);

  @override
  Widget build(BuildContext context) {
    // Colours are explicit so the field stays legible in system dark mode
    return RaisedSurface(
      radius: 16,
      dropOffsetY: 2,
      child: TextField(
        controller: controller,
        enabled: enabled,
        obscureText: obscureText,
        autocorrect: false,
        enableSuggestions: !obscureText,
        autofillHints: autofillHints,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        cursorColor: LoginColors.inputText,
        style: const TextStyle(color: LoginColors.inputText, fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: LoginColors.hint),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),
          suffixIcon: suffixIcon,
          border: OutlineInputBorder(
            borderRadius: _radius,
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: _radius,
            borderSide: const BorderSide(color: LoginColors.focus, width: 1.5),
          ),
        ),
      ),
    );
  }
}

/// Gradient pill "Entrar"; shows a spinner while the request is in flight.
class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.loading, required this.onPressed});

  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: !loading,
      label: 'Entrar',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LoginColors.buttonGradient,
          borderRadius: BorderRadius.all(Radius.circular(49)),
          boxShadow: [
            BoxShadow(
              color: Color(0x5C000000),
              offset: Offset(0, 5),
              blurRadius: 11,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: loading ? null : onPressed,
            child: SizedBox(
              height: 50,
              child: Center(
                child: loading
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Entrar',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
