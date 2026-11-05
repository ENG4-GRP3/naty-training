import 'package:flutter_test/flutter_test.dart';
import 'package:training/data/services/api/model/task_dto.dart';
import 'package:training/data/services/api/model/task_request_dto.dart';
import 'package:training/data/services/api/model/task_wire_format.dart';
import 'package:training/domain/models/task.dart';

void main() {
  // Strings exactly as the web's encodeEtapas/encodeFilas write them
  const webSteps = '1::Mover cards|0::Ver histórico';
  const webQueues = 'Suporte,Analista';

  group('steps', () {
    test('decode the web encoding', () {
      expect(TaskWireFormat.decodeSteps(webSteps), const [
        TaskStep(name: 'Mover cards', done: true),
        TaskStep(name: 'Ver histórico'),
      ]);
    });

    test('encode back to the same string', () {
      expect(
        TaskWireFormat.encodeSteps(TaskWireFormat.decodeSteps(webSteps)),
        webSteps,
      );
    });

    test('a step without a done flag is open, as on the web', () {
      expect(TaskWireFormat.decodeSteps('Abrir chamado'), const [
        TaskStep(name: 'Abrir chamado'),
      ]);
    });

    test('a | inside a name becomes / so it cannot split the step', () {
      expect(
        TaskWireFormat.encodeSteps(const [TaskStep(name: 'Entrada|Saída')]),
        '0::Entrada/Saída',
      );
    });

    test('empty and missing values mean no steps', () {
      expect(TaskWireFormat.decodeSteps(null), isEmpty);
      expect(TaskWireFormat.decodeSteps(''), isEmpty);
      expect(TaskWireFormat.decodeSteps('|'), isEmpty);
    });
  });

  test('queues split on commas and drop blanks', () {
    expect(TaskWireFormat.decodeQueues(' Suporte, ,Analista'), [
      'Suporte',
      'Analista',
    ]);
    expect(TaskWireFormat.encodeQueues(['Suporte', 'Analista']), webQueues);
  });

  test('every status round-trips through the database values', () {
    for (final status in TaskStatus.values) {
      expect(
        TaskWireFormat.decodeStatus(TaskWireFormat.encodeStatus(status)),
        status,
      );
    }
    expect(
      TaskWireFormat.encodeStatus(TaskStatus.inTraining),
      'em treinamento',
    );
    expect(TaskWireFormat.encodeStatus(TaskStatus.trained), 'concluido');
  });

  test('a TaskResponse becomes a Task', () {
    final task = TaskDto.fromJson({
      'id': '6f1c',
      'name': 'Uso do Kanban',
      'responsible': 'Carlos',
      'businessId': 'b1',
      'business': 'Distribuidora Norte',
      'step': webSteps,
      'department': webQueues,
      'status': 'em treinamento',
      'createdAt': '2026-04-04T11:03:56',
      'completeAt': null,
    }).toDomain();

    expect(task.status, TaskStatus.inTraining);
    expect(task.businessName, 'Distribuidora Norte');
    expect(task.queues, ['Suporte', 'Analista']);
    expect(task.steps.first.done, isTrue);
    expect(task.createdAt, DateTime(2026, 4, 4, 11, 3, 56));
    expect(task.completeAt, isNull);
  });

  test('a request carries the whole task, with a zone-less local date', () {
    final json = TaskRequestDto.fromTask(
      Task(
        id: 't',
        name: 'Uso do Kanban',
        status: TaskStatus.scheduled,
        businessId: 'b1',
        responsible: 'Carlos',
        queues: const ['Suporte', 'Analista'],
        steps: const [
          TaskStep(name: 'Mover cards', done: true),
          TaskStep(name: 'Ver histórico'),
        ],
        completeAt: DateTime(2026, 5, 1),
      ),
    ).toJson();

    expect(json, {
      'name': 'Uso do Kanban',
      'responsible': 'Carlos',
      'businessId': 'b1',
      'step': webSteps,
      'department': webQueues,
      'status': 'agendado',
      // What Spring reads as LocalDateTime, like the web's `${date}T00:00:00`
      'completeAt': '2026-05-01T00:00:00',
    });
  });
}
