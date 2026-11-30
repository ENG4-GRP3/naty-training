import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/assignment.dart';
import 'package:training/domain/models/quiz.dart';
import 'package:training/domain/models/task.dart';

QuestionDraft question(String statement, List<(String, bool)> options) =>
    QuestionDraft(
      statement: statement,
      options: [
        for (final (text, correct) in options)
          OptionDraft(text: text, correct: correct),
      ],
    );

void main() {
  group('pass rule', () {
    test('passing means strictly over 70%', () {
      expect(quizPasses(7, 10), isFalse);
      expect(quizPasses(8, 10), isTrue);
      expect(quizPasses(3, 4), isTrue);
      expect(quizPasses(2, 3), isFalse);
      expect(quizPasses(0, 0), isFalse);
    });

    test('the score is rounded down, as the server does', () {
      expect(quizScore(2, 3), 66);
      expect(quizScore(4, 5), 80);
      expect(quizScore(0, 0), 0);
    });
  });

  group('QuizDraft.problem', () {
    test('no questions means no quiz, which is fine', () {
      expect(const QuizDraft().problem, isNull);
    });

    test('a well-formed quiz has no problem', () {
      final quiz = QuizDraft(
        questions: [
          question('Onde fica o cadastro?', [
            ('No menu', true),
            ('Na busca', false),
          ]),
        ],
      );
      expect(quiz.problem, isNull);
    });

    test('names the question and option that are wrong, like the server', () {
      expect(
        QuizDraft(
          questions: [
            question('  ', [('a', true), ('b', false)]),
          ],
        ).problem,
        'Escreva o enunciado da pergunta 1.',
      );
      expect(
        QuizDraft(
          questions: [
            question('P', [('a', true)]),
          ],
        ).problem,
        'A pergunta 1 precisa de pelo menos 2 alternativas.',
      );
      expect(
        QuizDraft(
          questions: [
            question('P', [('a', true), (' ', false)]),
          ],
        ).problem,
        'Preencha a alternativa 2 da pergunta 1.',
      );
      expect(
        QuizDraft(
          questions: [
            question('P1', [('a', true), ('b', false)]),
            question('P2', [('a', true), ('b', true)]),
          ],
        ).problem,
        'Marque exatamente uma alternativa correta na pergunta 2.',
      );
      expect(
        QuizDraft(
          questions: [
            question('P', [('a', false), ('b', false)]),
          ],
        ).problem,
        'Marque exatamente uma alternativa correta na pergunta 1.',
      );
    });

    test('a video needs a YouTube link and a question, like the server', () {
      final one = [
        question('P', [('a', true), ('b', false)]),
      ];
      expect(
        QuizDraft(questions: one, videoUrl: 'youtu.be/aqz-KE-bpKQ').problem,
        isNull,
      );
      expect(
        QuizDraft(questions: one, videoUrl: '  ').problem,
        'Informe o link do vídeo ou desmarque "Adicionar Vídeo".',
      );
      expect(
        QuizDraft(questions: one, videoUrl: 'https://vimeo.com/1').problem,
        'Informe um link válido do YouTube.',
      );
      expect(
        const QuizDraft(videoUrl: 'https://youtu.be/aqz-KE-bpKQ').problem,
        'Adicione pelo menos uma pergunta para incluir um vídeo.',
      );
      // The questions are checked first
      expect(
        QuizDraft(
          questions: [
            question(' ', [('a', true), ('b', false)]),
          ],
          videoUrl: 'nope',
        ).problem,
        'Escreva o enunciado da pergunta 1.',
      );
    });
  });

  group('TaskDraft.changesAssigneeOf', () {
    const queue = TaskAssignee(
      type: AssigneeType.queue,
      id: 'q1',
      name: 'Suporte',
    );
    const task = Task(
      id: 't1',
      name: 'Treino',
      status: TaskStatus.pending,
      assignee: queue,
    );

    test('the same target is not a change, whatever its name says', () {
      const draft = TaskDraft(
        name: 'Treino',
        businessId: 'b1',
        assignee: TaskAssignee(
          type: AssigneeType.queue,
          id: 'q1',
          name: 'Outro nome',
        ),
      );
      expect(draft.changesAssigneeOf(task), isFalse);
    });

    test('another target, or none, is a change', () {
      const other = TaskDraft(
        name: 'Treino',
        businessId: 'b1',
        assignee: TaskAssignee(type: AssigneeType.user, id: 'q1'),
      );
      const none = TaskDraft(name: 'Treino', businessId: 'b1');
      expect(other.changesAssigneeOf(task), isTrue);
      expect(none.changesAssigneeOf(task), isTrue);
      expect(none.changesAssigneeOf(task.copyWith(assignee: null)), isFalse);
    });
  });
}
