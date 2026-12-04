import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

Future<bool> savePlatformFile({
  required String filename,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final path = await FilePicker.saveFile(
    fileName: filename,
    bytes: bytes,
  );
  return path != null;
}
