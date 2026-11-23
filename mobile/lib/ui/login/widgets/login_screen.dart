import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../config/providers.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_images.dart';
import '../../core/themes/login_colors.dart';
import '../../core/ui/raised_surface.dart';
import 'google_sign_in_button.dart';
import '../view_model/login_state.dart';
import '../view_model/login_view_model.dart';

/// Sign-in screen with the branding and form layered over the login gradient.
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
    _openDashboard();
  }

  Future<void> _submitGoogle({String? idToken}) async {
    FocusScope.of(context).unfocus();
    final signedIn = await ref
        .read(loginViewModelProvider.notifier)
        .signInWithGoogle(idToken: idToken);
    if (!signedIn || !mounted) return;
    _openDashboard();
  }

  void _openDashboard() {
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(Routes.dashboard, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginViewModelProvider);

    if (kIsWeb && ref.watch(googleSignInConfiguredProvider)) {
      ref.listen(googleSignInWebIdTokenProvider, (previous, next) {
        next.whenData((idToken) => unawaited(_submitGoogle(idToken: idToken)));
      });
    }

    final colors = LoginColors.of(context);

    // Dark gradient in both themes and no AppBar: light status bar icons
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.background,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: colors.backgroundGradient),
          child: SafeArea(
            child: LayoutBuilder(
              // Centred when it fits, scrollable once the keyboard is up
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              AppImages.logo,
                              width: 250,
                              semanticLabel: 'Secretária Naty',
                            ),
                            const SizedBox(height: 54),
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
    final googleSignInConfigured = ref.watch(googleSignInConfiguredProvider);
    final supportsNativeGoogleSignIn =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final supportsGoogleSignIn = supportsNativeGoogleSignIn || kIsWeb;

    final googleSignInWebState = kIsWeb && googleSignInConfigured
        ? ref.watch(googleSignInWebIdTokenProvider)
        : null;
    final colors = LoginColors.of(context);

    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(Routes.forgotPassword),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.inputText,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 48),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.standard,
                    textStyle: const TextStyle(fontSize: 11),
                  ),
                  child: const Text('Esqueci a senha'),
                ),
                IconButton(
                  tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                  color: colors.inputText,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                  ),
                ),
              ],
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 48,
            ),
          ),
          if (state.errorMessage case final message?) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: LoginColors.error, fontSize: 14),
              ),
            ),
          ],
          const SizedBox(height: 22),
          const _OrDivider(),
          const SizedBox(height: 18),
          if (supportsGoogleSignIn && googleSignInConfigured) ...[
            Center(
              child: kIsWeb
                  ? GoogleSignInButton(
                      dark: Theme.of(context).brightness == Brightness.dark,
                    )
                  : _GoogleSignInButton(
                      onPressed: enabled ? () => _submitGoogle() : null,
                    ),
            ),
            if (googleSignInWebState?.hasError ?? false) ...[
              const SizedBox(height: 12),
              const Text(
                'Não foi possível iniciar o login com Google. Verifique a configuração do OAuth.',
                textAlign: TextAlign.center,
                style: TextStyle(color: LoginColors.error, fontSize: 13),
              ),
            ],
          ],

          const SizedBox(height: 42),
          Center(
            child: SizedBox(
              width: 190,
              child: _SubmitButton(
                loading: state.isSubmitting,
                onPressed: _submit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Colors.white70, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            'ou',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const Expanded(child: Divider(color: Colors.white70, thickness: 1)),
      ],
    );
  }
}

class _GoogleSignInButton extends StatelessWidget {
  const _GoogleSignInButton({this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = LoginColors.of(context);
    final border = colors.googleBorder;
    final shape = StadiumBorder(
      side: border == null ? BorderSide.none : BorderSide(color: border),
    );

    return Semantics(
      button: true,
      label: 'Entrar com o Google',
      child: Material(
        color: colors.googleFill,
        shape: shape,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 205,
            height: 36,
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
                Flexible(
                  child: Text(
                    'Entrar com o Google',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.googleText,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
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
    this.suffixIconConstraints,
  });

  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final List<String> autofillHints;
  final TextInputAction textInputAction;
  final bool obscureText;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;
  final BoxConstraints? suffixIconConstraints;

  static final _radius = BorderRadius.circular(16);

  @override
  Widget build(BuildContext context) {
    final colors = LoginColors.of(context);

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
        cursorColor: colors.inputText,
        style: TextStyle(color: colors.inputText, fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: colors.hint),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),
          suffixIcon: suffixIcon,
          suffixIconConstraints: suffixIconConstraints,
          isDense: true,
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
              height: 46,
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
