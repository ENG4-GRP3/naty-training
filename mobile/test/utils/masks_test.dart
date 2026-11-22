import 'package:flutter_test/flutter_test.dart';
import 'package:training/ui/core/ui/masked_input_formatter.dart';
import 'package:training/utils/masks.dart';

void main() {
  test('masks CNPJ, CEP and phone, and leaves odd values as they came', () {
    expect(maskCnpj('15120464000109'), '15.120.464/0001-09');
    expect(maskCnpj('48055059000'), '48055059000');
    expect(maskCep('85900060'), '85900-060');
    expect(maskPhone('45999990001'), '(45) 99999-0001');
    expect(maskPhone('4533330004'), '(45) 3333-0004');
    expect(maskPhone(null), '');
  });

  test('the formatter masks while typing and drops extra digits', () {
    final cnpj = MaskedInputFormatter(cnpjMask);
    TextEditingValue type(MaskedInputFormatter f, String text) => f
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

    expect(type(cnpj, '12').text, '12');
    expect(type(cnpj, '123').text, '12.3');
    expect(type(cnpj, '15120464000109999').text, '15.120.464/0001-09');
    expect(
      type(MaskedInputFormatter.phone(), '4533330004').text,
      '(45) 3333-0004',
    );
    expect(
      type(MaskedInputFormatter.phone(), '45999990001').text,
      '(45) 99999-0001',
    );
  });
}
