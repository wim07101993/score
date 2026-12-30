import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/playback/sounds_download.dart';

/// Shows under every page how far the download of the instruments is, where
/// the system does not.
class const SoundsDownloadBar({
  super.key,
  required final SoundsDownload download,
  required final ValueListenable<bool> isShownBySystem,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<SoundsDownloadBar> createState() => _SoundsDownloadBarState();
}

class _SoundsDownloadBarState() extends State<SoundsDownloadBar> {
  bool _isHidden = false;

  /// A download that went on without the app may have run out of its sign-in,
  /// which only the app can renew.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    widget.download.addListener(_showTheNextOne);
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(widget.download.tryAgain()),
    );
  }

  @override
  void dispose() {
    widget.download.removeListener(_showTheNextOne);
    _lifecycle.dispose();
    super.dispose();
  }

  void _showTheNextOne() {
    if (_isHidden &&
        widget.download.value.activity != SoundsActivity.downloading) {
      setState(() => _isHidden = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.download, widget.isShownBySystem]),
      builder: (context, child) {
        final status = widget.download.value;
        final isShown =
            status.activity == SoundsActivity.downloading &&
            !widget.isShownBySystem.value &&
            !_isHidden;
        return Column(
          children: [
            Expanded(child: child!),
            if (isShown)
              Material(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LinearProgressIndicator(value: status.progress),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Downloading the instruments:'
                                ' ${status.arrived} of'
                                ' ${status.wanted.length}',
                              ),
                            ),
                            TextButton(
                              onPressed: widget.download.cancel,
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => setState(() => _isHidden = true),
                              child: const Text('Hide'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
      child: widget.child,
    );
  }
}
