import 'dart:async';
import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:file_picker/file_picker.dart';
import 'package:score/features/sets/models.dart';

/// Asks for a picture to put up as the poster of a set, and answers what is in
/// it, or `null` when nothing was picked.
///
/// The picker is asked for the kinds the server takes, by extension; what the
/// picture really is, is read out of it afterwards, which is what decides.
class PickPosterImage({
  required super.monitor,
}) extends BehaviourWithoutInput<Uint8List?> {
  @override
  String get description => 'pick poster image';

  @override
  FutureOr<Uint8List?> action(BehaviourTrack? track) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: posterFileExtensions,
    );
    final file = picked.firstOrNull;
    if (file == null) {
      return null;
    }
    return await file.readAsBytes();
  }
}
