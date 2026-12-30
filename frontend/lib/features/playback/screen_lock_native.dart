import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('app.wvl.score/screen');

/// Only on Android, in MainActivity.kt: a desktop does not go dark halfway a
/// song.
void platformHoldScreen({required bool isHeld}) {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  unawaited(
    _channel
        .invokeMethod<void>('keepOn', isHeld)
        // The music plays all the same.
        .catchError((_) {}),
  );
}
