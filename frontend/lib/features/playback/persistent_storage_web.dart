import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<void> platformAskForPersistentStorage() async {
  try {
    await web.window.navigator.storage.persist().toDart;
  } catch (_) {
    // A browser that does not know this clears what it wants, as it did.
  }
}
