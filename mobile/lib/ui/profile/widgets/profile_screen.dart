import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../core/themes/dashboard_theme.dart';
import '../view_model/profile_view_model.dart';

/// Aba Perfil: usuário conectado e botão de sair.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: DashboardColors.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: DashboardColors.surfaceHigh,
                    child: Icon(
                      Icons.person_rounded,
                      color: DashboardColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session?.username ?? 'Não conectado',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Text(
                          'Treinamentos com dados simulados',
                          style: TextStyle(
                            color: DashboardColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (session != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  // O AppShell volta para o login quando a sessão termina
                  onPressed: ref
                      .read(profileViewModelProvider.notifier)
                      .signOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sair'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
