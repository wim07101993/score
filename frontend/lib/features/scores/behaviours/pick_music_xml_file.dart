import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:file_picker/file_picker.dart';
import 'package:score/features/scores/musicxml_file.dart';

class PickMusicXmlFile({
  required super.monitor,
}) extends BehaviourWithoutInput<String?> {
  @override
  String get description => 'picking musicxml file';

  @override
  FutureOr<String?> action(BehaviourTrack? track) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      // `mxl` is MusicXML compressed, which a good many notation programs
      // export to and scores are shared online as. Leaving it out does not
      // make those files go away; it only greys them out in the picker of
      // somebody who has nothing else to upload.
      allowedExtensions: const ['musicxml', 'xml', 'mxl'],
    );
    if (file == null) {
      return null;
    }
    return readMusicXmlFile(await file.readAsBytes());
  }
}
