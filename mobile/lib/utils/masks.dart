//Brazilian document masks, shared by the company form and its cards.
//
// The API stores CNPJ, CEP and phone as bare digits, so the app keeps digits
// everywhere and only masks them for display and while typing.

/// `12.345.678/0001-90`
const String cnpjMask = '##.###.###/####-##';

/// `85900-000`
const String cepMask = '#####-###';

/// [input] with everything but digits removed.
String digitsOf(String? input) => (input ?? '').replaceAll(RegExp(r'\D'), '');

/// Pours the digits of [input] into [mask], where `#` stands for a digit.
///
/// Stops at the last digit, so a partial value never ends in a separator, and
/// drops the digits that do not fit.
String applyMask(String input, String mask) {
  final digits = digitsOf(input);
  final out = StringBuffer();
  var next = 0;
  for (var i = 0; i < mask.length && next < digits.length; i++) {
    if (mask[i] == '#') {
      out.write(digits[next++]);
    } else {
      out.write(mask[i]);
    }
  }
  return out.toString();
}

/// The phone mask that fits [digits]: landline (10) or mobile (11).
String phoneMaskFor(String digits) =>
    digits.length > 10 ? '(##) #####-####' : '(##) ####-####';

/// `12.345.678/0001-90` for 14 digits; anything else as it came.
String maskCnpj(String? raw) {
  final digits = digitsOf(raw);
  return digits.length == 14 ? applyMask(digits, cnpjMask) : (raw ?? '');
}

/// `85900-000` for 8 digits; anything else as it came.
String maskCep(String? raw) {
  final digits = digitsOf(raw);
  return digits.length == 8 ? applyMask(digits, cepMask) : (raw ?? '');
}

/// `(45) 99999-0001` for 11 digits, `(45) 3333-0004` for 10; anything else as
/// it came.
String maskPhone(String? raw) {
  final digits = digitsOf(raw);
  return digits.length == 10 || digits.length == 11
      ? applyMask(digits, phoneMaskFor(digits))
      : (raw ?? '');
}
