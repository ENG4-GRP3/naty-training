import 'package:freezed_annotation/freezed_annotation.dart';

/// Reads a date that Jackson may emit either as an ISO-8601 string or, when
/// `WRITE_DATES_AS_TIMESTAMPS` is enabled, as epoch milliseconds.
class FlexibleDateTimeConverter implements JsonConverter<DateTime, Object?> {
  const FlexibleDateTimeConverter();

  @override
  DateTime fromJson(Object? json) => switch (json) {
    final int millis => DateTime.fromMillisecondsSinceEpoch(millis),
    final num millis => DateTime.fromMillisecondsSinceEpoch(millis.toInt()),
    final String text =>
      DateTime.tryParse(text) ?? (throw FormatException('date', text)),
    _ => throw FormatException('Unsupported date value', json),
  };

  @override
  Object toJson(DateTime object) => object.toUtc().toIso8601String();
}
