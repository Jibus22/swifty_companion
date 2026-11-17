sealed class const Result<T, E>();

final class const Ok<T, E>(final T value) extends Result<T, E>;

final class const Err<T, E>(final E error) extends Result<T, E>;

/// All Ok -> Ok(values); the first Err -> that error.
/// Strict on purpose (like zod's z.array): one bad entry fails the whole list.
Result<List<T>, E> sequence<T, E>(Iterable<Result<T, E>> results) {
  final values = <T>[];
  for (final result in results) {
    switch (result) {
      case Ok(:final value):
        values.add(value);
      case Err(:final error):
        return Err(error);
    }
  }
  return Ok(values);
}
