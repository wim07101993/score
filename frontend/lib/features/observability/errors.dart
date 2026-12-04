import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

void catchUncaughtErrors({
  required Logger flutterErrors,
  required Logger platformErrors,
}) {
  FlutterError.onError = (details) {
    flutterErrors.severe('$details', details, details.stack);
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    platformErrors.severe('$error', error, stackTrace);
    return false;
  };
}
