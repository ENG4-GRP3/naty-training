import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../core/error_message.dart';
import '../../core/themes/dashboard_theme.dart';
import '../../tasks/view_model/task_list_view_model.dart';
import '../view_model/dashboard_view_model.dart';
import 'training_card.dart';

/// Aba Treinamentos: "Meus" ou "Todos". A USER has nothing to choose between:
/// the server only sends them their own.
class TrainingsScreen extends ConsumerStatefulWidget {
  const TrainingsScreen({super.key});

  @override
  ConsumerState<TrainingsScreen> createState() => _TrainingsScreenState();
}

class _TrainingsScreenState extends ConsumerState<TrainingsScreen> {
  bool _onlyMine = true;

  // A falha aparece na tela pelo AsyncError
  Future<void> _reload() => ref.read(taskListProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final canSeeAll = ref.watch(currentRoleProvider).isPrivileged;
    final trainings = ref.watch(trainingsProvider(canSeeAll && _onlyMine));

    return Scaffold(
      appBar: AppBar(title: const Text('Treinamentos')),
      body: Column(
        children: [
          if (canSeeAll)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('Meus')),
                    ButtonSegment(value: false, label: Text('Todos')),
                  ],
                  selected: {_onlyMine},
                  onSelectionChanged: (selection) =>
                      setState(() => _onlyMine = selection.first),
                ),
              ),
            ),
          Expanded(
            child: trainings.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        errorMessageFor(error),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: DashboardColors.of(context).textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _reload,
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                      'Nenhum treinamento encontrado.',
                      style: TextStyle(
                        color: DashboardColors.of(context).textSecondary,
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  color: DashboardColors.of(context).primary,
                  onRefresh: _reload,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) =>
                        TrainingCard(training: list[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
