import 'dart:async';

class Debouncer<T>(
  final Future<void> Function(T value) func,
) {
  Completer<void> invocationCompleter = Completer()..complete();
  Completer<void>? nextInvocationCompleter;

  void invoke(T value) {
    if (nextInvocationCompleter != null) {
      return;
    }
    final completer = Completer();
    nextInvocationCompleter = completer;
    unawaited(
      Future(() async {
        try {
          await invocationCompleter.future;
        } catch (_) {
          // ignore: we do not want to know whether something went wrong, just
          // whether the previous task finished.
        }

        invocationCompleter = completer;
        nextInvocationCompleter = null;

        try {
          await func(value);
        } catch (_) {
          // ignore: we do not want to know whether something went wrong, just
          // whether the function finished.
        }
        completer.complete();
      }),
    );
  }
}
