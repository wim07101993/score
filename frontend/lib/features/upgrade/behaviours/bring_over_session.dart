import 'dart:convert';

import 'package:behaviour/behaviour.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:oidc/oidc.dart';
import 'package:score/features/upgrade/storage/previous_version_store.dart';

class BringOverSession({
  super.monitor,
  required final PreviousVersionStore previous,
  required final OidcUserManager manager,
  required final Logger logger,
}) extends BehaviourWithoutInput<void> {
  static const _tokenKey = 'auth_token_response';

  @override
  String get description =>
      'signing in with the session of the previous version';

  @override
  Future<void> action(BehaviourTrack? track) async {
    final stored = await previous.setting(_tokenKey);
    if (stored == null) {
      return;
    }
    await manager.init();
    if (manager.currentUser == null) {
      final refreshToken = switch (jsonDecode(stored)) {
        {'refresh_token': final String token} => token,
        _ => null,
      };
      if (refreshToken != null) {
        try {
          await manager.refreshToken(overrideRefreshToken: refreshToken);
        } catch (error, stackTrace) {
          logger.info(
            'the session of the previous version is no longer valid',
            error,
            stackTrace,
          );
          await previous.keepSetting(_tokenKey, null);
          return;
        }
        if (manager.currentUser == null) {
          return;
        }
      }
    }
    await previous.keepSetting(_tokenKey, null);
  }
}
