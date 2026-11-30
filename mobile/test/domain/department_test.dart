import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/lookups.dart';

void main() {
  test('a queue name must be filled in, fit, and have no comma', () {
    expect(Department.nameProblem('Suporte N2'), isNull);
    expect(Department.nameProblem('  '), 'Informe o nome da fila.');
    expect(
      Department.nameProblem('Suporte,Analista'),
      'O nome da fila não pode ter vírgula.',
    );
    expect(Department.nameProblem('x' * 100), isNull);
    expect(
      Department.nameProblem('x' * 101),
      'O nome da fila pode ter no máximo 100 caracteres.',
    );
  });
}
