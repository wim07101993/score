import 'package:oidc/oidc.dart';
import 'package:score/config.dart';
import 'package:score/features/auth/user_info.dart';
import 'package:score/notifiers/store_notifier.dart';

typedef UserChanges = Stream<OidcUser?>;

class AuthNotifier({
  required final UserChanges userChanges,
  required final OidcConfig config,
}) extends StreamNotifier<UserInfo?> {
  this : super(initial: null) {
    follow(
      userChanges.map(
        (user) => user == null
            ? null
            : UserInfo(oidcUser: user, rolesKey: config.rolesKey),
      ),
    );
  }
}
