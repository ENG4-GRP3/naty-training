/// Outcome of a data-layer call.
///
/// Repositories return a [Result] instead of throwing so ViewModels can render
/// failures as state rather than wrapping every call in try/catch.
sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok<T>;

  const factory Result.error(Object error, [StackTrace? stackTrace]) = Error<T>;

  /// The value on success, or `null` when this is an [Error].
  T? get valueOrNull => switch (this) {
    Ok<T>(:final value) => value,
    Error<T>() => null,
  };

  bool get isOk => this is Ok<T>;
  bool get isError => this is Error<T>;
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;

  @override
  String toString() => 'Result.ok($value)';
}

final class Error<T> extends Result<T> {
  const Error(this.error, [this.stackTrace]);

  final Object error;
  final StackTrace? stackTrace;

  @override
  String toString() => 'Result.error($error)';
}
