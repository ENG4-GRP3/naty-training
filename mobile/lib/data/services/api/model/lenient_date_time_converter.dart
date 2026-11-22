import 'package:freezed_annotation/freezed_annotation.dart';

/// Reads an optional date without ever failing.
///
/// Jackson writes a `LocalDateTime` as an ISO-8601 string, as epoch
/// milliseconds when `WRITE_DATES_AS_TIMESTAMPS` is on, or as an array such as
/// `[2026, 4, 4, 10, 52, 9]` when the JSR-310 module is set up another way.
/// Anything else, and anything that does not parse, becomes `null`: a company
/// whose creation date is unreadable is just not counted as new, instead of
/// the whole list failing to load.
class LenientDateTimeConverter implements JsonConverter<DateTime?, Object?> {
  const LenientDateTimeConverter();

  @override
  DateTime? fromJson(Object? json) => switch (json) {
    final String text => DateTime.tryParse(text),
    final num millis => DateTime.fromMillisecondsSinceEpoch(millis.toInt()),
    final List<dynamic> parts => _fromParts(parts),
    _ => null,
  };

  @override
  Object? toJson(DateTime? object) => object?.toIso8601String();

  static DateTime? _fromParts(List<dynamic> parts) {
    if (parts.length < 3 || parts.any((part) => part is! num)) return null;
    int at(int index) =>
        index < parts.length ? (parts[index] as num).toInt() : 0;
    return DateTime(at(0), at(1), at(2), at(3), at(4), at(5));
  }
}
