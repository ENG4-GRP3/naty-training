import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/business_model.dart';

void main() {
  test('situations map to the values the database accepts', () {
    expect(BusinessSituation.fromWire('ativo'), BusinessSituation.active);
    expect(
      BusinessSituation.fromWire('desativado'),
      BusinessSituation.inactive,
    );
    expect(
      BusinessSituation.fromWire('concluido'),
      BusinessSituation.completed,
    );
    expect(BusinessSituation.fromWire('???'), BusinessSituation.pending);
    expect(BusinessSituation.inactive.wire, 'desativado');
  });

  test('a company is new only in the month of its creation date', () {
    final now = DateTime(2026, 11, 21);
    const base = BusinessModel(id: '1', name: 'A');
    expect(base.isCreatedInMonthOf(now), isFalse); // no date: not new
    expect(
      base.copyWith(createdAt: DateTime(2026, 11, 1)).isCreatedInMonthOf(now),
      isTrue,
    );
    expect(
      base.copyWith(createdAt: DateTime(2025, 11, 1)).isCreatedInMonthOf(now),
      isFalse,
    );
  });

  test('the draft explains what is wrong before anything is sent', () {
    const ok = BusinessDraft(name: 'Atlas', cnpj: '48055059000100');
    expect(ok.problem(), isNull);
    expect(ok.copyWith(name: ' ').problem(), 'Informe o nome da empresa.');
    expect(
      ok.copyWith(cnpj: '123').problem(),
      'Informe um CNPJ com 14 dígitos.',
    );
    // An old record keeps its short CNPJ while the field is left alone
    expect(ok.copyWith(cnpj: '123').problem(keepingCnpj: '123'), isNull);
    expect(ok.copyWith(cep: '859').problem(), 'Informe um CEP com 8 dígitos.');
    expect(
      ok.copyWith(phone: '123').problem(),
      'Informe um telefone válido com DDD.',
    );
    expect(
      ok.copyWith(email: 'x').problem(),
      startsWith('Informe um email válido'),
    );
  });
}
