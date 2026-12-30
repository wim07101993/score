import 'package:score/features/playback/screen_lock_native.dart'
    if (dart.library.js_interop) 'package:score/features/playback/screen_lock_web.dart';

/// Keeps the screen from going dark while music plays that somebody reads
/// along with.
class const ScreenLock() {
  void hold({required bool isHeld}) => platformHoldScreen(isHeld: isHeld);
}
