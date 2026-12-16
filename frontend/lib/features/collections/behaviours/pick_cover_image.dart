import 'dart:async';
import 'dart:typed_data';

import 'package:behaviour/behaviour.dart';
import 'package:file_picker/file_picker.dart';

/// Asks for an image to make the cover of a collection. The bytes are read
/// through the picker rather than from a path, which is what works in a
/// browser as well as on a device.
class PickCoverImage({
  required super.monitor,
}) extends BehaviourWithoutInput<Uint8List?> {
  @override
  String get description => 'picking a cover image';

  @override
  FutureOr<Uint8List?> action(BehaviourTrack? track) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg'],
    );
    final file = picked.firstOrNull;
    if (file == null) {
      return null;
    }
    return await file.readAsBytes();
  }
}
