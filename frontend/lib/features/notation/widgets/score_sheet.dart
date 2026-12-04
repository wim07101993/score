import 'package:flutter/material.dart';
import 'package:score/features/notation/sheet_palette.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

export 'package:score/features/notation/sheet_palette.dart';

class const ScoreSheet({
  super.key,
  required final ScoreController controller,
  final EdgeInsets padding = const EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 8,
  ),

  final SheetPalette? palette,
}) extends StatefulWidget {
  @override
  State<ScoreSheet> createState() => _ScoreSheetState();
}

class _ScoreSheetState extends State<ScoreSheet> {
  SheetPalette? _applied;
  ScoreController? _appliedTo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyPalette();
  }

  @override
  void didUpdateWidget(ScoreSheet old) {
    super.didUpdateWidget(old);
    _applyPalette();
  }

  SheetPalette get _palette =>
      widget.palette ??
      SheetPalette.forBrightness(Theme.of(context).brightness);

  void _applyPalette() {
    final palette = _palette;
    final controller = widget.controller;
    if (palette == _applied && identical(controller, _appliedTo)) {
      return;
    }
    _applied = palette;
    _appliedTo = controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.style = _styleFor(palette);
      }
    });
  }

  EngravingStyle _styleFor(SheetPalette palette) => EngravingStyle(
    colors: NotationColors(
      ink: palette.ink,
      staffLines: palette.ink,
      editorial: palette.fadedInk,
      background: palette.paper,
      honourSourceColors: false,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MusicScoreView(
      controller: widget.controller,
      padding: widget.padding,
      backgroundColor: _palette.paper,
    );
  }
}
