import 'package:freezed_annotation/freezed_annotation.dart';

/// Writes a date the way Spring reads a `LocalDateTime`: the device's wall
/// clock with no zone, e.g. `2026-05-01T00:00:00`, as the web app sends it.
///
/// A UTC timestamp would be shifted by the device's offset, so a training
/// scheduled for midnight in Brazil would land at 03:00 on the server.
class LocalDateTimeConverter implements JsonConverter<DateTime?, String?> {
  const LocalDateTimeConverter();

  @override
  DateTime? fromJson(String? json) =>
      json == null ? null : DateTime.parse(json);

  @override
  String? toJson(DateTime? object) {
    if (object == null) return null;
    final local = object.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-'
        '${two(local.day)}T${two(local.hour)}:${two(local.minute)}:'
        '${two(local.second)}';
  }
}
