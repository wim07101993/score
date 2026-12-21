import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/scores/debouncer.dart';

const _delay = Duration(milliseconds: 20);

Future<void> _wait([Duration duration = _delay]) =>
    Future<void>.delayed(duration * 3);

void main() {
  test('runs once with the last value, after it stops being invoked', () async {
    final ran = <int>[];
    final debouncer = Debouncer<int>(
      delay: _delay,
      func: (value) async => ran.add(value),
    );

    debouncer
      ..invoke(1)
      ..invoke(2)
      ..invoke(3);
    expect(ran, isEmpty);
    expect(debouncer.isPending, isTrue);

    await _wait();
    expect(ran, [3]);
    expect(debouncer.isPending, isFalse);
  });

  test('runs straight away when flushed', () async {
    final ran = <int>[];
    final debouncer = Debouncer<int>(
      delay: const Duration(hours: 1),
      func: (value) async => ran.add(value),
    );

    debouncer
      ..invoke(1)
      ..flush();
    await Future<void>.delayed(Duration.zero);

    expect(ran, [1]);
  });

  test('does nothing when flushed with nothing waiting', () async {
    final ran = <int>[];
    Debouncer<int>(
      delay: _delay,
      func: (value) async => ran.add(value),
    ).flush();
    await _wait();

    expect(ran, isEmpty);
  });

  test('forgets what is waiting when cancelled', () async {
    final ran = <int>[];
    final debouncer = Debouncer<int>(
      delay: _delay,
      func: (value) async => ran.add(value),
    );

    debouncer
      ..invoke(1)
      ..cancel();
    expect(debouncer.isPending, isFalse);

    await _wait();
    debouncer.flush();
    await _wait();
    expect(ran, isEmpty);

    debouncer.invoke(2);
    await _wait();
    expect(ran, [2]);
  });

  test('never runs twice at the same time, and runs the latest last', () async {
    final started = <int>[];
    final running = <Completer<void>>[];
    final debouncer = Debouncer<int>(
      delay: _delay,
      func: (value) {
        started.add(value);
        final completer = Completer<void>();
        running.add(completer);
        return completer.future;
      },
    );

    debouncer.invoke(1);
    await _wait();
    expect(started, [1]);

    debouncer.invoke(2);
    await _wait();
    debouncer.invoke(3);
    await _wait();
    expect(started, [1]);
    expect(debouncer.isPending, isTrue);

    running.single.complete();
    await _wait();
    expect(started, [1, 3]);

    running.last.complete();
    await _wait();
    expect(debouncer.isPending, isFalse);
  });

  test('keeps going after a run that failed', () async {
    final ran = <int>[];
    final errors = <Object>[];
    await runZonedGuarded(() async {
      final debouncer = Debouncer<int>(
        delay: _delay,
        func: (value) async {
          ran.add(value);
          if (value == 1) {
            throw StateError('failed');
          }
        },
      );

      debouncer.invoke(1);
      await _wait();
      debouncer.invoke(2);
      await _wait();
    }, (error, _) => errors.add(error));

    expect(ran, [1, 2]);
    expect(errors, hasLength(1));
  });
}
