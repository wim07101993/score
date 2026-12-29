import 'dart:math' as math;

import 'package:behaviour/behaviour.dart';
import 'package:score/features/files/file_saver.dart';
import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/notation/sheet_layout.dart';
import 'package:score/features/notation/sheet_palette.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_score/songbird_score.dart' as songbird;

enum EngravedScoreFormat({
  required final String mediaType,
  required final String extension,
}) {
  pdf(mediaType: 'application/pdf', extension: 'pdf'),
  png(mediaType: 'image/png', extension: 'png'),
}

class const DownloadEngravedScoreParams({
  required final Score metadata,

  /// The music to draw: in the key and with the parts it should have.
  required final songbird.Score music,
  required final bool hideEmptyParts,
  required final SheetLayout layout,
  required final EngravedScoreFormat format,
});

/// Saves a score as it looks on paper, for who has no music software to open
/// the score file with.
class DownloadEngravedScore({
  required super.monitor,
}) extends Behaviour<DownloadEngravedScoreParams, void> {
  static const PaperSize _paper = PaperSize.a4;

  /// The width of the page in pixels. With staves of 7 mm on A4, a staff space
  /// is 16 of them.
  static const double _pageWidth = 1920;
  static const double _staffSpace = 16;

  /// The longest picture that phones and browsers can be counted on to draw.
  static const double _maxPictureHeight = 8192;

  @override
  String get description => 'download engraved score';

  @override
  Future<void> action(
    DownloadEngravedScoreParams input,
    BehaviourTrack? track,
  ) async {
    final font = await loadBravura();
    // A copy, as the one on the screen can be transposed while this is drawn.
    final music = input.music.copy();
    if (input.hideEmptyParts && music.parts.length > 1) {
      // The lines after the first have only the abbreviations to tell whose
      // staves they are.
      for (final part in music.parts) {
        if (part.printName && (part.abbreviation ?? '').isEmpty) {
          part.abbreviation = part.name;
        }
      }
    }

    // The controller of the sheet on the screen, as it also has a wide measure
    // and a long title fit on the page.
    final sheet = SheetController(score: music)
      ..setFont(font)
      ..zoom = _staffSpace / ScoreController.defaultBaseStaffSpace
      ..style = input.layout.applyTo(
        EngravingStyle(
          hideEmptyParts: input.hideEmptyParts,
          colors: NotationColors(
            ink: SheetPalette.light.ink,
            staffLines: SheetPalette.light.ink,
            editorial: SheetPalette.light.fadedInk,
            honourSourceColors: false,
          ),
          fonts: const NotationFonts.all('Roboto'),
        ),
      );
    final ScoreLayout layout;
    final double staffSpace;
    final EngravingStyle style;
    try {
      layout = sheet.layoutFor(_pageWidth);
      staffSpace = sheet.staffSpace;
      style = sheet.style;
    } finally {
      sheet.dispose();
    }

    final bytes = switch (input.format) {
      EngravedScoreFormat.pdf => await renderScoreToPdf(
        score: music,
        font: font,
        style: style,
        // ignore: avoid_redundant_argument_values, the staff height is of it
        paper: _paper,
        staffHeight: 4 * staffSpace * _paper.width / _pageWidth,
      ),
      EngravedScoreFormat.png => await renderScoreToPng(
        layout: layout,
        font: font,
        style: style,
        staffSpace: math.min(
          staffSpace,
          _maxPictureHeight / layout.size.height,
        ),
      ),
    };

    final title = input.metadata.title.trim();
    final name = title.isEmpty
        ? input.metadata.id
        : title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_');
    await saveFile(
      bytes: bytes,
      mimeType: input.format.mediaType,
      filename: '$name.${input.format.extension}',
    );
  }
}
