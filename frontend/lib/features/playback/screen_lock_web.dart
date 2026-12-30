import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool _isWanted = false;
web.WakeLockSentinel? _lock;

void platformHoldScreen({required bool isHeld}) {
  _isWanted = isHeld;
  unawaited(_follow());
}

Future<void> _follow() async {
  try {
    if (_isWanted) {
      final lock = await web.window.navigator.wakeLock.request('screen').toDart;
      await _lock?.release().toDart;
      _lock = lock;
    }
    // It may have been let go of while the browser was asked.
    if (!_isWanted) {
      await _lock?.release().toDart;
      _lock = null;
    }
  } catch (_) {
    // Not every browser has it, and one that is low on power refuses.
  }
}
