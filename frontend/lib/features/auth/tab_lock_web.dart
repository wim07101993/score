import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

Future<T> platformUnderTabLock<T>(
  String name,
  Future<T> Function() body,
) async {
  if (!web.window.navigator.has('locks')) {
    return await body();
  }

  final done = Completer<T>();
  JSPromise<JSAny?> granted(web.Lock? _) => () async {
    try {
      done.complete(await body());
    } catch (error, stackTrace) {
      done.completeError(error, stackTrace);
    }
  }().toJS;
  try {
    await web.window.navigator.locks.request(name, granted.toJS).toDart;
  } catch (_) {
    if (!done.isCompleted) {
      return await body();
    }
  }
  return await done.future;
}
