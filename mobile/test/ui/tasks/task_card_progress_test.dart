import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/assignment.dart';
import 'package:training/domain/models/task.dart';
import 'package:training/ui/tasks/widgets/task_card.dart';

void main() {
  const task = Task(
    id: 'task-1',
    name: 'Uso do Kanban',
    status: TaskStatus.inTraining,
    assignee: TaskAssignee(type: AssigneeType.queue, id: 'q1', name: 'Suporte'),
    quizQuestionCount: 4,
    progress: TaskProgress(assigned: 5, completed: 2, inProgress: 1),
  );

  Future<void> pumpCard(
    WidgetTester tester,
    Task task, {
    VoidCallback? onShowProgress,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TaskCard(task: task, onShowProgress: onShowProgress),
      ),
    ),
  );

  testWidgets('shows who it is assigned to and how many passed', (
    tester,
  ) async {
    await pumpCard(tester, task);

    expect(find.text('Fila Suporte · 2 de 5 aprovados'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(0.4, 0.001));
  });

  testWidgets('tapping it opens the progress', (tester) async {
    var opened = 0;
    await pumpCard(tester, task, onShowProgress: () => opened++);

    await tester.tap(
      find.bySemanticsLabel('Ver progresso: Fila Suporte · 2 de 5 aprovados'),
    );

    expect(opened, 1);
  });

  testWidgets('a task nobody is assigned to shows no progress row', (
    tester,
  ) async {
    await pumpCard(
      tester,
      const Task(id: 'task-2', name: 'Livre', status: TaskStatus.pending),
    );

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('aprovad'), findsNothing);
  });

  testWidgets('a quiz waiting for its assignee says how big it is', (
    tester,
  ) async {
    await pumpCard(
      tester,
      const Task(
        id: 'task-3',
        name: 'Só questionário',
        status: TaskStatus.pending,
        quizQuestionCount: 1,
      ),
    );

    expect(
      find.text('Sem atribuição · Questionário com 1 pergunta'),
      findsOneWidget,
    );
  });
}
