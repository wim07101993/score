import 'package:behaviour/behaviour.dart';

extension ExceptionOrValue<T> on ExceptionOr<T> {
  T orThrow() => switch (this) {
    Success(:final value) => value,
    Failed(:final reason) => throw reason,
  };

  T? get valueOrNull => switch (this) {
    Success(:final value) => value,
    Failed() => null,
  };
}
