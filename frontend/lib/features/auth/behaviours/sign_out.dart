import 'package:behaviour/behaviour.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:oidc/oidc.dart';
import 'package:score/features/auth/storage/data_owner_store.dart';
import 'package:score/features/sync/behaviours/forget_favourite_scores.dart';
import 'package:score/features/sync/behaviours/forget_sets_and_collections.dart';

class SignOut({
  super.monitor,
  required final OidcUserManager manager,
  required final DataOwnerStore owners,
  required final ForgetSetsAndCollections forget,
  required final ForgetFavouriteScores forgetFavouriteScores,
  required final Logger logger,
}) extends BehaviourWithoutInput<void> {
  @override
  String get description => 'sign out';

  @override
  Future<void> action(BehaviourTrack? track) async {
    try {
      await manager.revokeRefreshToken(forgetUser: false);
    } catch (error, stackTrace) {
      logger.warning(
        'the refresh token could not be revoked',
        error,
        stackTrace,
      );
    }
    await manager.forgetUser();
    await forget.action(track);
    await forgetFavouriteScores.action(track);
    await owners.keepOwner(null);
  }
}
