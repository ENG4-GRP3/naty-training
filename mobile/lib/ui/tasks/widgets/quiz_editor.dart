import 'package:flutter/material.dart';

import '../../../domain/models/quiz.dart';
import '../../../utils/youtube.dart';
import '../../core/themes/task_colors.dart';

/// One question as the task form edits it: its statement, its options, and
/// which option is the correct one.
class QuizQuestionField {
  QuizQuestionField({
    String statement = '',
    List<String> options = const ['', ''],
    this.correctIndex = 0,
  }) : statement = TextEditingController(text: statement),
       options = [for (final o in options) TextEditingController(text: o)];

  factory QuizQuestionField.fromDraft(QuestionDraft draft) {
    final correct = draft.options.indexWhere((o) => o.correct);
    return QuizQuestionField(
      statement: draft.statement,
      options: [for (final o in draft.options) o.text],
      correctIndex: correct == -1 ? 0 : correct,
    );
  }

  final TextEditingController statement;
  final List<TextEditingController> options;
  int correctIndex;

  QuestionDraft toDraft() => QuestionDraft(
    statement: statement.text,
    options: [
      for (var i = 0; i < options.length; i++)
        OptionDraft(text: options[i].text, correct: i == correctIndex),
    ],
  );

  void dispose() {
    statement.dispose();
    for (final option in options) {
      option.dispose();
    }
  }
}

/// The quiz's video as the task form edits it: whether "Adicionar Vídeo" is
/// ticked, and the YouTube link. Unticking keeps the link typed so far, in
/// case it is ticked again, but sends no video.
class QuizVideoField {
  QuizVideoField({String? url})
    : enabled = url != null,
      url = TextEditingController(text: url ?? '');

  bool enabled;
  final TextEditingController url;

  /// Fills the field with a saved quiz's [videoUrl].
  void load(String? videoUrl) {
    enabled = videoUrl != null;
    url.text = videoUrl ?? '';
  }

  /// The link to save: null when unticked, as typed (maybe empty) otherwise.
  String? toDraft() => enabled ? url.text : null;

  void dispose() => url.dispose();
}

/// The questions of a task's quiz, each with its options and the correct one
/// marked, and the video shown before them. [questions] and [video] belong to
/// the form, which this edits in place and tells about every change through
/// [onChanged].
class QuizEditor extends StatelessWidget {
  const QuizEditor({
    required this.questions,
    required this.video,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final List<QuizQuestionField> questions;
  final QuizVideoField video;
  final VoidCallback onChanged;
  final bool enabled;

  void _addQuestion() {
    questions.add(QuizQuestionField());
    onChanged();
  }

  void _removeQuestion(QuizQuestionField question) {
    questions.remove(question);
    question.dispose();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VideoSection(video: video, enabled: enabled, onChanged: onChanged),
        if (questions.isEmpty)
          Text(
            'Sem questionário. Com um, quem recebe a tarefa precisa acertar '
            'mais de $quizPassPercent% para concluí-la.',
            style: text.bodySmall?.copyWith(
              color: TaskColors.of(context).textMuted,
            ),
          ),
        for (var i = 0; i < questions.length; i++)
          _QuestionCard(
            key: ObjectKey(questions[i]),
            number: i + 1,
            question: questions[i],
            enabled: enabled,
            onChanged: onChanged,
            onRemove: () => _removeQuestion(questions[i]),
          ),
        if (questions.length < QuizDraft.maxQuestions)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: enabled ? _addQuestion : null,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Adicionar pergunta'),
            ),
          ),
      ],
    );
  }
}

/// "Adicionar Vídeo", and the YouTube link once it is ticked.
class _VideoSection extends StatelessWidget {
  const _VideoSection({
    required this.video,
    required this.enabled,
    required this.onChanged,
  });

  final QuizVideoField video;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final link = video.url.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          value: video.enabled,
          onChanged: enabled
              ? (checked) {
                  video.enabled = checked ?? false;
                  onChanged();
                }
              : null,
          title: const Text('Adicionar Vídeo'),
          subtitle: const Text(
            'Um vídeo do YouTube, exibido antes das perguntas',
          ),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          dense: true,
        ),
        if (video.enabled)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              key: const ValueKey('quiz-video-url'),
              controller: video.url,
              enabled: enabled,
              keyboardType: TextInputType.url,
              autocorrect: false,
              maxLength: youtubeLinkMaxLength,
              onChanged: (_) => onChanged(),
              decoration: InputDecoration(
                labelText: 'Link do YouTube',
                hintText: 'https://www.youtube.com/watch?v=…',
                helperText:
                    'Quem recebe a tarefa assiste ao vídeo antes de responder.',
                errorText:
                    link.trim().isNotEmpty && youtubeVideoId(link) == null
                    ? 'Link do YouTube inválido.'
                    : null,
                prefixIcon: const Icon(Icons.ondemand_video_rounded),
                counterText: '',
                isDense: true,
              ),
            ),
          ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.question,
    required this.enabled,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final int number;
  final QuizQuestionField question;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  void _addOption() {
    question.options.add(TextEditingController());
    onChanged();
  }

  void _removeOption(int index) {
    final removed = question.options.removeAt(index);
    removed.dispose();
    // Keep the same option marked correct, or the first if it was this one
    if (question.correctIndex == index) {
      question.correctIndex = 0;
    } else if (question.correctIndex > index) {
      question.correctIndex--;
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: TaskColors.of(context).cardBackground,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: TaskColors.of(context).borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pergunta $number',
                    style: text.labelLarge?.copyWith(
                      color: TaskColors.purpleHeader,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remover pergunta $number',
                  onPressed: enabled ? onRemove : null,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextField(
                controller: question.statement,
                enabled: enabled,
                maxLength: QuizDraft.maxStatement,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => onChanged(),
                decoration: const InputDecoration(
                  labelText: 'Enunciado',
                  counterText: '',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Alternativas: marque a correta',
              style: text.bodySmall?.copyWith(
                color: TaskColors.of(context).textMuted,
              ),
            ),
            RadioGroup<int>(
              groupValue: question.correctIndex,
              onChanged: (index) {
                if (index == null) return;
                question.correctIndex = index;
                onChanged();
              },
              child: Column(
                children: [
                  for (var i = 0; i < question.options.length; i++)
                    Row(
                      children: [
                        Radio<int>(value: i, enabled: enabled),
                        Expanded(
                          child: TextField(
                            controller: question.options[i],
                            enabled: enabled,
                            maxLength: QuizDraft.maxOptionText,
                            textCapitalization: TextCapitalization.sentences,
                            onChanged: (_) => onChanged(),
                            decoration: InputDecoration(
                              hintText: 'Alternativa ${i + 1}',
                              counterText: '',
                              isDense: true,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remover alternativa ${i + 1}',
                          // Every question keeps at least two options
                          onPressed: enabled && question.options.length > 2
                              ? () => _removeOption(i)
                              : null,
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (question.options.length < QuizDraft.maxOptions)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: enabled ? _addOption : null,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Adicionar alternativa'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A quiz that can no longer change, listed with its correct answers.
class LockedQuizSummary extends StatelessWidget {
  const LockedQuizSummary({required this.quiz, super.key});

  final QuizDraft quiz;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: TaskColors.of(context).textMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Já respondido; não pode ser alterado.',
                style: text.bodySmall?.copyWith(
                  color: TaskColors.of(context).textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (quiz.videoUrl case final url?) ...[
          Row(
            children: [
              Icon(
                Icons.ondemand_video_rounded,
                size: 16,
                color: TaskColors.of(context).textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SelectableText('Vídeo: $url', style: text.bodySmall),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        for (var i = 0; i < quiz.questions.length; i++) ...[
          Text(
            '${i + 1}. ${quiz.questions[i].statement}',
            style: text.bodyMedium,
          ),
          for (final option in quiz.questions[i].options)
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 2),
              child: Row(
                children: [
                  Icon(
                    option.correct
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: 16,
                    color: option.correct
                        ? TaskColors.purpleHeader
                        : TaskColors.of(context).textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(option.text, style: text.bodySmall)),
                ],
              ),
            ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
