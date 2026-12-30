import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen from going dark while [isWanted], for somebody who reads
/// along without touching it. Not while another page covers this one.
class const KeepScreenOn({
  required final bool isWanted,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<KeepScreenOn> createState() => _KeepScreenOnState();
}

class _KeepScreenOnState() extends State<KeepScreenOn> {
  /// There is one screen, and while one page makes room for the next both are
  /// here.
  static final _wantedBy = <_KeepScreenOnState>{};

  static bool _isOn = false;
  static bool _isToggling = false;

  void _want({required bool isWanted}) {
    isWanted ? _wantedBy.add(this) : _wantedBy.remove(this);
    unawaited(_toggle());
  }

  /// One after another, so that it ends with what is wanted last.
  static Future<void> _toggle() async {
    if (_isToggling) return;
    _isToggling = true;
    while (_isOn != _wantedBy.isNotEmpty) {
      _isOn = !_isOn;
      try {
        await WakelockPlus.toggle(enable: _isOn);
      } catch (_) {
        // Not every browser or desktop can, and one that is low on power
        // refuses. The score is there all the same.
      }
    }
    _isToggling = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(covariant KeepScreenOn oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow();
  }

  void _follow() => _want(
    isWanted: widget.isWanted && TickerMode.valuesOf(context).enabled,
  );

  @override
  void dispose() {
    _want(isWanted: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
