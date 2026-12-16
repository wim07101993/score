import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:file_picker/file_picker.dart';
import 'package:score/features/scores/musicxml_file.dart';

/// Picking as many MusicXML files as the player selects: one score, or every
/// score of a book at once.
///
/// What comes back is the files, not what is in them. A book is a couple of
/// hundred files, and read all at once they are that many documents held in
/// memory for as long as the player takes to look through them and the slowest
/// upload takes after that. Read when they are needed — one at a time while
/// they are reviewed (UploadReview), and again as each is sent — there are only
/// ever a few. A file that is not a score is found out then too, as that one
/// file saying so, rather than as the whole pick failing over one bad file in
/// a folder of good ones.
///
/// [PickMusicXmlFile] is the one that picks a single file, for replacing a
/// score that is already there.
class PickMusicXmlFiles({
  required super.monitor,
}) extends BehaviourWithoutInput<List<PickedMusicXmlFile>> {
  @override
  String get description => 'picking musicxml files';

  @override
  FutureOr<List<PickedMusicXmlFile>> action(BehaviourTrack? track) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      // The same files PickMusicXmlFile offers, `.mxl` among them for the same
      // reason: it is what a good many scores are shared as.
      allowedExtensions: const ['musicxml', 'xml', 'mxl'],
    );
    track?.addAttribute('files', files.length.toString());
    return [
      for (final file in files)
        PickedMusicXmlFile(
          name: file.name,
          path: file.path,
          read: () async => readMusicXmlFile(await file.readAsBytes()),
        ),
    ];
  }
}

/// A MusicXML file the player picked, not read yet.
class const PickedMusicXmlFile({
  /// The name of the file, which is how the player tells the files apart
  /// before any of them has been read.
  required final String name,

  /// Where the file is on the device, where the platform says: a desktop
  /// does, a browser and a phone hand over the file without it.
  final String? path,

  required final Future<String> Function() read,
});
