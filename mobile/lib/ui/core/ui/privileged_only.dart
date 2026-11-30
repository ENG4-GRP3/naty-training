import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../routing/routes.dart';

/// Shows [child] to admins and supervisors only.
///
/// Hiding the buttons that lead to a page is not enough to keep a USER out of
/// it: the web build opens any route straight from the address bar. [child] is
/// not built for them, so it requests nothing either.
class PrivilegedOnly extends ConsumerWidget {
  const PrivilegedOnly({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(currentRoleProvider).isPrivileged) return child;

    final signedIn = ref.watch(authRepositoryProvider).isAuthenticated;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Apenas administradores e supervisores têm acesso a esta '
                  'tela.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  // Opened by URL there is nothing underneath to pop to
                  onPressed: () =>
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        signedIn ? Routes.dashboard : Routes.login,
                        (_) => false,
                      ),
                  child: const Text('Voltar ao início'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
