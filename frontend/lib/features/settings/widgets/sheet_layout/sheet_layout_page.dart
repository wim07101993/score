import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/features/notation/parts.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/notation/widgets/score_sheet.dart';
import 'package:score/features/settings/behaviours/set_sheet_layout.dart';
import 'package:score/features/settings/notifiers/settings_notifier.dart';
import 'package:score/features/settings/widgets/reset_look_button.dart';
import 'package:score/features/settings/widgets/sheet_layout/sheet_layout_controls.dart';

@RoutePage()
class const SheetLayoutPage({
  super.key,
}) extends StatefulWidget {
  static const sampleAsset = 'assets/sheet_layout_sample.musicxml';

  @override
  State<SheetLayoutPage> createState() => _SheetLayoutPageState();
}

class _SheetLayoutPageState() extends State<SheetLayoutPage> {
  final _settings = GetIt.I<SettingsNotifier>();

  SheetController? _sample;

  /// What a slider is dragged to, until it is kept.
  SheetLayout? _dragging;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSample());
  }

  @override
  void dispose() {
    _sample?.dispose();
    super.dispose();
  }

  Future<void> _loadSample() async {
    final musicXml = await rootBundle.loadString(SheetLayoutPage.sampleAsset);
    if (!mounted) {
      return;
    }
    final sample = SheetController(score: parseMusicXml(musicXml));
    if (MediaQuery.sizeOf(context).width < SheetController.minPageWindowWidth) {
      // Small enough to have more than one line of it on a phone, or the room
      // between them would not be seen.
      sample.zoom = 0.6;
    }
    setState(() => _sample = sample);
  }

  Future<void> _keep(SheetLayout layout) async {
    setState(() => _dragging = layout);
    await GetIt.I<SetSheetLayout>()(layout);
    // Unless it was changed again in the meantime.
    if (mounted && _dragging == layout) {
      setState(() => _dragging = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _settings,
      builder: (context, settings, _) {
        final layout = _dragging ?? settings.sheetLayout;
        final look = settings.pageLook(Theme.of(context).brightness);
        final sample = _sample;
        final sheet = sample == null
            ? const SizedBox()
            : ScoreSheet(
                controller: sample,
                palette: SheetPalette.lamp(
                  brightness: look.brightness,
                  warmth: look.warmth,
                ),
                layout: layout,
              );
        final controls = ListView(
          padding: EdgeInsets.only(
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(
                'This goes for every score, and is remembered on this device'
                ' and nowhere else.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            SheetLayoutControls(
              layout: layout,
              onChanged: (layout) => setState(() => _dragging = layout),
              onCommitted: _keep,
            ),
          ],
        );
        return Scaffold(
          appBar: AppBar(
            title: const Text('Score layout'),
            actions: [
              ResetLookButton(
                onPressed: layout == const SheetLayout()
                    ? null
                    : () => _keep(const SheetLayout()),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 840
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: sheet),
                      const VerticalDivider(width: 1),
                      SizedBox(width: 380, child: controls),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 2, child: sheet),
                      const Divider(height: 1),
                      Expanded(flex: 3, child: controls),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
