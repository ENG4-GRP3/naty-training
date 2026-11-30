import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/person.dart';

void main() {
  const valid = PersonDraft(
    name: 'Maria',
    email: 'maria@naty.com.br',
    phone: '45999990000',
    password: 'segredo1',
  );

  test('a complete draft has no problem, new or edited', () {
    expect(valid.problemFor(creating: true), isNull);
    expect(valid.copyWith(password: '').problemFor(creating: false), isNull);
  });

  test('a new person needs a password; an edit does not', () {
    final noPassword = valid.copyWith(password: '');
    expect(
      noPassword.problemFor(creating: true),
      'Nome, email, telefone e senha são obrigatórios.',
    );
    expect(noPassword.problemFor(creating: false), isNull);
  });

  test('name, email and phone are always required', () {
    expect(
      valid.copyWith(name: '  ').problemFor(creating: false),
      'Nome, email e telefone são obrigatórios.',
    );
    expect(valid.copyWith(email: '').problemFor(creating: true), isNotNull);
    expect(valid.copyWith(phone: '').problemFor(creating: true), isNotNull);
  });

  test('the email and phone are checked like on the web', () {
    expect(
      valid.copyWith(email: 'maria@naty').problemFor(creating: true),
      'Informe um email válido. Exemplo: usuario@gmail.com',
    );
    expect(
      valid.copyWith(phone: '999990000').problemFor(creating: true),
      'Informe um telefone válido com DDD.',
    );
    expect(
      valid.copyWith(phone: '4533330000').problemFor(creating: true),
      isNull,
    );
  });
}
