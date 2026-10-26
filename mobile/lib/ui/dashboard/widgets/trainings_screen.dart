import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/themes/dashboard_theme.dart';
import '../view_model/dashboard_view_model.dart';
import 'training_card.dart';

/// Aba Treinamentos: "Meus" ou "Todos".
class TrainingsScreen extends ConsumerStatefulWidget {
  const TrainingsScreen({super.key});

  @override
  ConsumerState<TrainingsScreen> createState() => _TrainingsScreenState();
}

class _TrainingsScreenState extends ConsumerState<TrainingsScreen> {
  bool _onlyMine = true;

  Future<void> _reload() async {
    try {
      ref.invalidate(trainingsProvider(_onlyMine));
      await ref.read(trainingsProvider(_onlyMine).future);
    } catch (_) {
      // A falha já aparece na tela pelo AsyncError
    }
  }

  @override
  Widget build(BuildContext context) {
    final trainings = ref.watch(trainingsProvider(_onlyMine));

    return Scaffold(
      appBar: AppBar(title: const Text('Treinamentos')),
      body: Column(
        children: [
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
                        '$error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: DashboardColors.textSecondary,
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
                  return const Center(
                    child: Text(
                      'Nenhum treinamento encontrado.',
                      style: TextStyle(color: DashboardColors.textSecondary),
                    ),
                  );
                }
                return RefreshIndicator(
                  color: DashboardColors.primary,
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
