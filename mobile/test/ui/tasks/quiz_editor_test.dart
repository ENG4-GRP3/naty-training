import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/ui/tasks/widgets/quiz_editor.dart';

void main() {
  late List<QuizQuestionField> questions;
  late QuizVideoField video;
  late int changes;

  setUp(() {
    questions = [
      QuizQuestionField(statement: 'P', options: const ['a', 'b']),
    ];
    video = QuizVideoField();
    changes = 0;
  });

  tearDown(() {
    for (final question in questions) {
      question.dispose();
    }
    video.dispose();
  });

  Future<void> pumpEditor(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            // Rebuilds on every change, as the task form does with setState
            child: StatefulBuilder(
              builder: (context, setState) => QuizEditor(
                questions: questions,
                video: video,
                onChanged: () => setState(() => changes++),
              ),
            ),
          ),
        ),
      ),
    );
  }

  final linkField = find.byKey(const ValueKey('quiz-video-url'));

  testWidgets('ticking Adicionar Vídeo asks for the link', (tester) async {
    await pumpEditor(tester);
    expect(find.text('Adicionar Vídeo'), findsOneWidget);
    expect(linkField, findsNothing);
    expect(video.toDraft(), isNull);

    await tester.tap(find.text('Adicionar Vídeo'));
    await tester.pump();

    expect(linkField, findsOneWidget);
    expect(changes, 1);
    expect(video.toDraft(), '');
  });

  testWidgets('a link that is not a YouTube video is flagged', (tester) async {
    await pumpEditor(tester);
    await tester.tap(find.text('Adicionar Vídeo'));
    await tester.pump();

    await tester.enterText(linkField, 'https://vimeo.com/1');
    await tester.pump();
    expect(find.text('Link do YouTube inválido.'), findsOneWidget);

    await tester.enterText(linkField, 'https://youtu.be/aqz-KE-bpKQ');
    await tester.pump();
    expect(find.text('Link do YouTube inválido.'), findsNothing);
    expect(video.toDraft(), 'https://youtu.be/aqz-KE-bpKQ');
  });

  testWidgets('unticking sends no video but keeps the link typed', (
    tester,
  ) async {
    video.load('https://www.youtube.com/watch?v=aqz-KE-bpKQ');
    await pumpEditor(tester);
    expect(linkField, findsOneWidget);

    await tester.tap(find.text('Adicionar Vídeo'));
    await tester.pump();

    expect(linkField, findsNothing);
    expect(video.toDraft(), isNull);
    expect(video.url.text, 'https://www.youtube.com/watch?v=aqz-KE-bpKQ');
  });
}
