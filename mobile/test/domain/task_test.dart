import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/task.dart';

void main() {
  Task taskWith(TaskStatus status, List<bool> done) => Task(
    id: 't',
    name: 'Uso do Kanban',
    status: status,
    steps: [
      for (var i = 0; i < done.length; i++)
        TaskStep(name: 'Etapa $i', done: done[i]),
    ],
  );

  group('withStepToggled', () {
    test('ticking the last open step trains the task', () {
      final task = taskWith(TaskStatus.inTraining, [true, false]);

      final next = task.withStepToggled(1);

      expect(next.steps[1].done, isTrue);
      expect(next.status, TaskStatus.trained);
    });

    test('unticking a step of a trained task puts it back in training', () {
      final task = taskWith(TaskStatus.trained, [true, true]);

      expect(task.withStepToggled(0).status, TaskStatus.inTraining);
    });

    test('any other toggle keeps the column', () {
      final task = taskWith(TaskStatus.pending, [false, false]);

      final next = task.withStepToggled(0);

      expect(next.steps.first.done, isTrue);
      expect(next.status, TaskStatus.pending);
    });

    test('a cancelled task stays cancelled even with every step done', () {
      final task = taskWith(TaskStatus.cancelled, [true, false]);

      expect(task.withStepToggled(1).status, TaskStatus.cancelled);
    });

    test('leaves the original untouched', () {
      final task = taskWith(TaskStatus.pending, [false]);

      task.withStepToggled(0);

      expect(task.steps.single.done, isFalse);
    });
  });

  group('TaskDraft.statusFor', () {
    TaskDraft draft({List<bool> done = const [], DateTime? scheduledFor}) =>
        TaskDraft(
          name: 'Nova',
          businessId: 'b',
          steps: [for (final d in done) TaskStep(name: 'x', done: d)],
          scheduledFor: scheduledFor,
        );

    test('a date schedules a new task; no date leaves it pending', () {
      expect(
        draft(scheduledFor: DateTime(2026, 11)).statusFor(),
        TaskStatus.scheduled,
      );
      expect(draft().statusFor(), TaskStatus.pending);
    });

    test('every step done means trained, whatever else is set', () {
      expect(
        draft(done: [true, true]).statusFor(current: TaskStatus.inTraining),
        TaskStatus.trained,
      );
    });

    test('a task already in training keeps its status when edited', () {
      expect(
        draft(
          scheduledFor: DateTime(2026, 11),
          done: [false],
        ).statusFor(current: TaskStatus.inTraining),
        TaskStatus.inTraining,
      );
    });

    test('a pending task gains a date and becomes scheduled', () {
      expect(
        draft(
          scheduledFor: DateTime(2026, 11),
        ).statusFor(current: TaskStatus.pending),
        TaskStatus.scheduled,
      );
    });
  });

  test('responsibility matches the name, ignoring case and spaces', () {
    const task = Task(
      id: 't',
      name: 'x',
      status: TaskStatus.pending,
      responsible: ' Natália ',
    );

    expect(task.isResponsibleFor('natália'), isTrue);
    expect(task.isResponsibleFor('Carlos'), isFalse);
  });
}
