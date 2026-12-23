import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logging/logging.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Moves the tokens of a sign-in from shared_preferences into the platform's
/// secret store.
///
/// Until the app gave package:oidc's default store a secret store to use, the
/// store kept the tokens in shared_preferences, which is a plain text file on
/// every platform but the web. Once it has one, it only reads them from there,
/// so a token left behind would both sign the player out at the update and
/// stay on disk unencrypted for as long as the provider honours it. Moving
/// them does neither.
///
/// The keys are how OidcDefaultStore 2.0.0 names the tokens of a manager
/// without an id, which is what the app has: `oidc.secureTokens.<name>`.
/// Should a later version name them otherwise, nothing is found here, and the
/// player signs in once more.
///
/// When the secret store refuses a token (on Linux: no keyring running in the
/// session), it is left where it is. The store falls back to shared_preferences
/// for whatever it cannot read from or write to the secret store, so the player
/// stays signed in, as before; the next start tries again.
Future<void> moveTokensIntoSecureStorage({
  required SharedPreferencesAsync preferences,
  required FlutterSecureStorage secureStorage,
  required Logger logger,
}) async {
  final keys = await preferences.getKeys();
  for (final key in keys.where((key) => key.startsWith('oidc.secureTokens.'))) {
    final value = await preferences.getString(key);
    if (value != null) {
      try {
        await secureStorage.write(key: key, value: value);
      } on PlatformException catch (error, stackTrace) {
        logger.warning(
          'the sign-in could not be moved into the secret store, it stays '
          'unencrypted in shared_preferences until it can',
          error,
          stackTrace,
        );
        return;
      }
    }
    await preferences.remove(key);
  }
}
