import 'package:flutter/foundation.dart';
import 'package:score/features/app_update/app_update_native.dart'
    if (dart.library.js_interop) 'package:score/features/app_update/app_update_web.dart';

ValueListenable<bool> get newVersionReady => platformNewVersionReady;

void startOnTheNewVersion() => platformStartOnTheNewVersion();
