import 'dart:typed_data';

/// A finished report, ready to be shared or saved.
class ReportFile {
  const ReportFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// The audit report's file name: `auditoria-distribuidora-norte-2026-11-01-a-2026-11-30.pdf`,
/// leaving out whatever it is not limited to.
String auditReportName({String? businessName, DateTime? from, DateTime? to}) {
  final company = businessName == null ? '' : _slug(businessName);
  final name = [
    'auditoria',
    if (company.isNotEmpty) company,
    if (from != null) _day(from),
    if (from != null && to != null && _day(from) != _day(to)) 'a-${_day(to)}',
  ].join('-');
  return '$name.pdf';
}

String _day(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

const _accented = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
const _plain = 'aaaaaeeeeiiiiooooouuuucn';

/// Lower-case letters, digits and hyphens only, so any system takes the name.
String _slug(String text) {
  final letters = text.toLowerCase().split('').map((letter) {
    final index = _accented.indexOf(letter);
    return index < 0 ? letter : _plain[index];
  });
  final slug = letters
      .join()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return slug.length <= 40
      ? slug
      : slug.substring(0, 40).replaceAll(RegExp(r'-+$'), '');
}
