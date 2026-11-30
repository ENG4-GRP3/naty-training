import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/quiz.dart';
import '../../core/error_message.dart';
import '../../core/themes/task_colors.dart';
import '../view_model/quiz_state.dart';
import '../view_model/quiz_view_model.dart';
import 'quiz_video_player.dart';

/// Answering the quiz of one assignment, one question at a time. Over
/// [quizPassPercent]% correct completes the assignment; otherwise it can be
/// tried again. When the quiz has a video, each attempt opens on it first; it
/// can be skipped, and watched again from the questions.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({required this.assignmentId, super.key});

  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = quizProvider(assignmentId);
    final quiz = ref.watch(provider);

    return Scaffold(
      backgroundColor: TaskColors.of(context).background,
      appBar: AppBar(
        backgroundColor: TaskColors.of(context).background,
        title: Text(quiz.value?.quiz.taskName ?? 'Questionário'),
      ),
      body: SafeArea(
        child: quiz.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _Message(
            message: errorMessageFor(error),
            actionLabel: 'Tentar novamente',
            onAction: () => ref.invalidate(provider),
          ),
          data: (state) {
            if (state.result case final result?) {
              return _ResultView(
                state: state,
                result: result,
                onRetry: ref.read(provider.notifier).retry,
              );
            }
            if (state.showingVideo && state.quiz.videoId != null) {
              return _VideoView(assignmentId: assignmentId, state: state);
            }
            if (state.quiz.isCompleted) {
              return _AlreadyPassed(
                state: state,
                onWatchVideo: ref.read(provider.notifier).watchVideo,
              );
            }
            if (state.questionCount == 0) {
              return const _Message(
                message: 'Esta tarefa ainda não tem questionário.',
              );
            }
            return _QuestionView(assignmentId: assignmentId, state: state);
          },
        ),
      ),
    );
  }
}

class _QuestionView extends ConsumerWidget {
  const _QuestionView({required this.assignmentId, required this.state});

  final String assignmentId;
  final QuizState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(quizProvider(assignmentId).notifier);
    final question = state.currentQuestion!;
    final text = Theme.of(context).textTheme;
    final number = state.current + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pergunta $number de ${state.questionCount}',
                      style: text.labelLarge?.copyWith(
                        color: TaskColors.of(context).textMuted,
                      ),
                    ),
                  ),
                  if (state.quiz.hasVideo)
                    TextButton.icon(
                      onPressed: state.isSubmitting
                          ? null
                          : viewModel.watchVideo,
                      icon: const Icon(Icons.ondemand_video_rounded),
                      label: const Text('Rever vídeo'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: number / state.questionCount,
                  minHeight: 6,
                  backgroundColor: TaskColors.of(context).cardBackground,
                  color: TaskColors.purpleHeader,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                question.statement,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              RadioGroup<String>(
                groupValue: state.currentAnswer,
                onChanged: (optionId) {
                  if (optionId != null) viewModel.select(optionId);
                },
                child: Column(
                  children: [
                    for (final option in question.options)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: RadioListTile<String>(
                          value: option.id,
                          enabled: !state.isSubmitting,
                          title: Text(option.text),
                          tileColor: TaskColors.of(context).cardBackground,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: state.currentAnswer == option.id
                                  ? TaskColors.purpleHeader
                                  : TaskColors.of(context).borderSubtle,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (state.errorMessage case final error?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Row(
            children: [
              if (!state.isFirst)
                Expanded(
                  child: OutlinedButton(
                    onPressed: state.isSubmitting ? null : viewModel.previous,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Anterior'),
                  ),
                ),
              if (!state.isFirst) const SizedBox(width: 12),
              Expanded(
                child: state.isLast
                    ? FilledButton(
                        onPressed: state.canSubmit
                            ? () => viewModel.submit()
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: TaskColors.purpleHeader,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: state.isSubmitting
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                state.allAnswered
                                    ? 'Enviar respostas'
                                    : 'Responda todas '
                                          '(${state.answeredCount}/${state.questionCount})',
                              ),
                      )
                    : FilledButton(
                        onPressed: state.currentAnswer == null
                            ? null
                            : viewModel.next,
                        style: FilledButton.styleFrom(
                          backgroundColor: TaskColors.purpleHeader,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Próxima'),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The quiz's video, before the questions. Nothing has to be watched: the
/// button goes to the questions at any time.
class _VideoView extends ConsumerWidget {
  const _VideoView({required this.assignmentId, required this.state});

  final String assignmentId;
  final QuizState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(quizProvider(assignmentId).notifier);
    final player = ref.watch(quizVideoPlayerProvider);
    final text = Theme.of(context).textTheme;
    final completed = state.quiz.isCompleted;
    final String action;
    if (completed) {
      action = 'Voltar';
    } else if (state.answers.isEmpty) {
      action = 'Responder questionário';
    } else {
      action = 'Voltar ao questionário';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          // Not a ListView, which would rebuild the player when scrolled away
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  completed
                      ? 'Vídeo do treinamento'
                      : 'Assista ao vídeo antes de responder',
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (!completed) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Ele apresenta o conteúdo do questionário. Você pode '
                    'revê-lo a qualquer momento enquanto responde.',
                    style: text.bodyMedium?.copyWith(
                      color: TaskColors.of(context).textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: player(state.quiz.videoId!),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: FilledButton(
            onPressed: viewModel.startQuiz,
            style: FilledButton.styleFrom(
              backgroundColor: TaskColors.purpleHeader,
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(action),
          ),
        ),
      ],
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.state,
    required this.result,
    required this.onRetry,
  });

  final QuizState state;
  final QuizResult result;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = result.passed
        ? const Color(0xFF18BD95)
        : Theme.of(context).colorScheme.error;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 8),
        Icon(
          result.passed ? Icons.verified_rounded : Icons.replay_rounded,
          size: 56,
          color: color,
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(
            result.passed ? 'Aprovado!' : 'Não foi desta vez',
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${result.score}%',
          textAlign: TextAlign.center,
          style: text.displaySmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          'Você acertou ${result.correct} de ${result.total}.',
          textAlign: TextAlign.center,
          style: text.bodyLarge,
        ),
        const SizedBox(height: 4),
        Text(
          result.passed
              ? 'Tarefa concluída. O responsável já vê seu resultado.'
              : 'É preciso acertar mais de ${result.passPercent}%. '
                    'Revise as perguntas marcadas e tente de novo.',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(
            color: TaskColors.of(context).textMuted,
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < state.quiz.questions.length; i++)
          _QuestionOutcome(
            number: i + 1,
            question: state.quiz.questions[i],
            correct: result.correctByQuestion[state.quiz.questions[i].id],
          ),
        const SizedBox(height: 20),
        if (!result.passed)
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: TaskColors.purpleHeader,
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Tentar novamente'),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => Navigator.of(context).maybePop(),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          child: const Text('Voltar para minhas tarefas'),
        ),
      ],
    );
  }
}

class _QuestionOutcome extends StatelessWidget {
  const _QuestionOutcome({
    required this.number,
    required this.question,
    required this.correct,
  });

  final int number;
  final QuizQuestion question;
  final bool? correct;

  @override
  Widget build(BuildContext context) {
    final ok = correct ?? false;
    return Card(
      color: TaskColors.of(context).cardBackground,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
          color: ok
              ? const Color(0xFF18BD95)
              : Theme.of(context).colorScheme.error,
          semanticLabel: ok ? 'Acertou' : 'Errou',
        ),
        title: Text('$number. ${question.statement}'),
      ),
    );
  }
}

class _AlreadyPassed extends StatelessWidget {
  const _AlreadyPassed({required this.state, required this.onWatchVideo});

  final QuizState state;
  final VoidCallback onWatchVideo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.verified_rounded, size: 56, color: Color(0xFF18BD95)),
        const SizedBox(height: 12),
        Text(
          'Você já foi aprovado',
          textAlign: TextAlign.center,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Melhor nota: ${state.quiz.bestScore ?? 0}% em '
          '${state.quiz.attempts} '
          '${state.quiz.attempts == 1 ? 'tentativa' : 'tentativas'}.',
          textAlign: TextAlign.center,
          style: text.bodyLarge,
        ),
        const SizedBox(height: 24),
        if (state.quiz.hasVideo) ...[
          FilledButton.icon(
            onPressed: onWatchVideo,
            style: FilledButton.styleFrom(
              backgroundColor: TaskColors.purpleHeader,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.ondemand_video_rounded),
            label: const Text('Assistir ao vídeo'),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton(
          onPressed: () => Navigator.of(context).maybePop(),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          child: const Text('Voltar para minhas tarefas'),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
