import 'package:score/features/playback/persistent_storage_native.dart'
    if (dart.library.js_interop) 'package:score/features/playback/persistent_storage_web.dart';

/// Asks the browser not to clear what the app keeps when room runs low. An
/// installed app has nothing to ask.
Future<void> askForPersistentStorage() => platformAskForPersistentStorage();
