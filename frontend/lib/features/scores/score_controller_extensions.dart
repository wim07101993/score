import 'package:score/features/notation/sheet_controller.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

extension SheetControllerExtensions on SheetController {
  ScoreViewSettings get viewSettings => ScoreViewSettings(
    transposition: transposition.chromaticSemitones,
    hiddenParts: score.parts
        .where((part) => !isPartVisible(part))
        .map((part) => part.id)
        .toList(growable: false),
    zoom: chosenZoom,
  );
}

extension ScoreControllerExtensions on ScoreController {
  void transposeTo(int semitones) {
    final wanted = semitones.clamp(
      ScoreViewSettings.minTransposition,
      ScoreViewSettings.maxTransposition,
    );
    if (wanted == transposition.chromaticSemitones) {
      return;
    }
    resetTransposition();
    transposeBySemitones(wanted);
  }

  void applyViewSettings(ScoreViewSettings settings) {
    transposeTo(settings.transposition);
    final parts = score.parts;
    if (parts.any((part) => !settings.isHidden(part.id))) {
      showOnlyParts(parts.where((part) => !settings.isHidden(part.id)));
    } else {
      showAllParts();
    }
    zoom = settings.zoom;
  }
}
