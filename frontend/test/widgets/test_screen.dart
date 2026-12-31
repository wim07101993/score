import 'package:flutter_test/flutter_test.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

/// Stands in for the screen of the device, and remembers what it was asked.
class TestScreen() extends WakelockPlusPlatformInterface {
  final toggles = <bool>[];
  bool refuses = false;

  bool get isKeptOn => toggles.isNotEmpty && toggles.last;

  void install() {
    final before = wakelockPlusPlatformInstance;
    addTearDown(() => wakelockPlusPlatformInstance = before);
    wakelockPlusPlatformInstance = this;
  }

  @override
  Future<void> toggle({required bool enable}) async {
    if (refuses) throw Exception('low on power');
    toggles.add(enable);
  }
}
