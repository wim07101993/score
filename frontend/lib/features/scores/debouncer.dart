import 'dart:async';

class Debouncer<T>({
  required final Duration delay,
  required final Future<void> Function(T value) func,
}) {
  Timer? timer;
  (T,)? waiting;
  bool isRunning = false;

  bool get isPending => waiting != null || isRunning;

  void invoke(T value) {
    waiting = (value,);
    timer?.cancel();
    timer = Timer(delay, flush);
  }

  /// Forgets what is waiting. What is already running is not stopped.
  void cancel() {
    timer?.cancel();
    waiting = null;
  }

  void flush() {
    timer?.cancel();
    final value = waiting;
    if (isRunning || value == null) {
      return;
    }
    waiting = null;
    isRunning = true;
    unawaited(
      func(value.$1).whenComplete(() {
        isRunning = false;
        if (!(timer?.isActive ?? false)) {
          flush();
        }
      }),
    );
  }
}
