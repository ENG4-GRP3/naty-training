import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:velocity_x/velocity_x.dart';

import '../../../config/app_config.dart';
import '../../../config/providers.dart';
import '../../../routing/routes.dart';
import '../../core/ui/labeled_value.dart';
import '../view_model/home_state.dart';
import '../view_model/home_view_model.dart';

/// Placeholder landing screen.
///
/// It exists to prove the scaffold wiring end to end — DI, Riverpod, Dio and
/// the theme — and is meant to be replaced by the Kanban board.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const routeName = '/';

  /// `FilledButton.icon` builds a private subclass, so `find.byType` cannot
  /// reach it — tests locate the button by this key.
  static const checkBackendButtonKey = Key('home.checkBackend');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeViewModelProvider);
    final viewModel = ref.read(homeViewModelProvider.notifier);
    final session = ref.watch(sessionProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('NatyTraining')),
      body: SafeArea(
        child: VStack([
          'Mobile scaffold'.text.headlineSmall(context).bold.make(),
          'Replace this screen with the Kanban board.'.text
              .bodyMedium(context)
              .color(Theme.of(context).colorScheme.onSurfaceVariant)
              .make(),
          24.heightBox,
          Card(
            child: VStack([
              LabeledValue(
                label: 'Environment',
                value: AppConfig.environment.name,
              ),
              12.heightBox,
              LabeledValue(label: 'API base URL', value: AppConfig.apiBaseUrl),
              12.heightBox,
              LabeledValue(
                label: 'Session',
                value: session == null
                    ? 'Signed out'
                    : '${session.username} '
                          '(${session.effectiveRole.name})',
              ),
            ], crossAlignment: CrossAxisAlignment.start).p16(),
          ),
          16.heightBox,
          _ProbeResult(state: state),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(Routes.tasks),
            icon: const Icon(Icons.view_kanban_outlined),
            label: const Text('Abrir Tela de Tarefas (Kanban)'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          12.heightBox,
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(Routes.dashboard),
            icon: const Icon(Icons.dashboard_outlined),
            label: const Text('Abrir Dashboard e Treinamentos'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          12.heightBox,
          FilledButton.icon(
            key: checkBackendButtonKey,
            onPressed: state.isChecking ? null : viewModel.checkBackend,
            icon: state.isChecking
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.wifi_tethering),
            label: Text(
              state.isChecking ? 'Checking…' : 'Check backend connection',
            ),
          ),
        ], crossAlignment: CrossAxisAlignment.start).p24(),
      ),
    );
  }
}

class _ProbeResult extends StatelessWidget {
  const _ProbeResult({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    if (state.probe == BackendProbeStatus.idle || state.isChecking) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final reachable = state.probe == BackendProbeStatus.reachable;
    final foreground = reachable ? colorScheme.onSurface : colorScheme.error;

    return HStack([
      Icon(
        reachable ? Icons.check_circle_outline : Icons.error_outline,
        color: foreground,
        size: 20,
      ),
      12.widthBox,
      Expanded(
        child: (state.detail ?? (reachable ? 'Reachable' : 'Unreachable')).text
            .bodyMedium(context)
            .color(foreground)
            .make(),
      ),
    ], crossAlignment: CrossAxisAlignment.start);
  }
}
