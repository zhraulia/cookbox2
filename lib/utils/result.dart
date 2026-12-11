/// Tipe hasil standar (Result pattern) untuk memisahkan nilai sukses dan error
/// tanpa melempar exception melintasi batas lapisan arsitektur.
sealed class Result<T> {
  const Result();

  /// Membuat hasil sukses dengan [value].
  const factory Result.ok(T value) = Ok._;

  /// Membuat hasil gagal dengan [error].
  const factory Result.error(Exception error) = Error._;
}

/// Representasi hasil sukses.
final class Ok<T> extends Result<T> {
  const Ok._(this.value);

  /// Nilai hasil operasi.
  final T value;

  @override
  String toString() => 'Result<$T>.ok($value)';
}

/// Representasi hasil gagal.
final class Error<T> extends Result<T> {
  const Error._(this.error);

  /// Exception penyebab kegagalan.
  final Exception error;

  @override
  String toString() => 'Result<$T>.error($error)';
}
