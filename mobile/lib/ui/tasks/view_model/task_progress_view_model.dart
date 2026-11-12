import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/assignment.dart';
import '../../../domain/models/quiz.dart';
import '../../../utils/result.dart';

/// Each person a task reaches and how far they have got, for the admin's
/// progress sheet. Read fresh every time the sheet opens.
final taskProgressProvider = FutureProvider.autoDispose
    .family<List<AssigneeProgress>, String>((ref, taskId) async {
      final result = await ref
          .watch(taskRepositoryProvider)
          .getProgress(taskId);
      return switch (result) {
        Ok(:final value) => value,
        Error(:final error) => throw error,
      };
    });

/// A task's quiz with its answers, to fill the form when editing it.
final taskQuizProvider = FutureProvider.autoDispose
    .family<AuthoredQuiz, String>((ref, taskId) async {
      final result = await ref.watch(taskRepositoryProvider).getQuiz(taskId);
      return switch (result) {
        Ok(:final value) => value,
        Error(:final error) => throw error,
      };
    });
