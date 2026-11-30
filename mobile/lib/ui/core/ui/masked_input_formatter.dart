import 'package:flutter/services.dart';

import '../../../utils/masks.dart';

/// Keeps a text field's content in the shape of a mask while the user types:
/// `#` takes a digit, every other character is a fixed separator.
///
/// Only digits are accepted, and the caret stays at the end, which is what
/// typing and backspacing on a phone keyboard need.
class MaskedInputFormatter extends TextInputFormatter {
  /// One mask for every length, such as [cnpjMask] or [cepMask].
  MaskedInputFormatter(String mask) : _maskFor = ((_) => mask);

  /// Landline or mobile, depending on how many digits were typed.
  MaskedInputFormatter.phone() : _maskFor = phoneMaskFor;

  final String Function(String digits) _maskFor;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = digitsOf(newValue.text);
    final text = applyMask(digits, _maskFor(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
