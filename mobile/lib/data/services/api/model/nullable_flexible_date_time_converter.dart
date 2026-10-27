import 'package:freezed_annotation/freezed_annotation.dart';

import 'flexible_date_time_converter.dart';

/// [FlexibleDateTimeConverter] for optional dates such as `completeAt`, which
/// the backend sends as `null` until a task is scheduled or finished.
class NullableFlexibleDateTimeConverter
    implements JsonConverter<DateTime?, Object?> {
  const NullableFlexibleDateTimeConverter();

  static const _converter = FlexibleDateTimeConverter();

  @override
  DateTime? fromJson(Object? json) =>
      json == null ? null : _converter.fromJson(json);

  @override
  Object? toJson(DateTime? object) =>
      object == null ? null : _converter.toJson(object);
}
