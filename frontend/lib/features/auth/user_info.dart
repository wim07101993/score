import 'package:oidc/oidc.dart';

class const UserInfo({
  required final OidcUser oidcUser,
  required final String rolesKey,
}) {
  static const String scoreViewerRole = 'score_viewer';
  static const String scoreEditorRole = 'score_editor';

  String? get accessToken => oidcUser.token.accessToken;
  String? get id => oidcUser.claims.subject;
  // From the ID token and the provider's user info together: a provider only
  // puts the profile in the ID token when it is told to (Zitadel: "User Info
  // inside ID Token"), and the user info always has it.
  String? get name => oidcUser.aggregatedClaims['name'] as String?;
  String? get email => oidcUser.aggregatedClaims['email'] as String?;

  Map<String, dynamic> get roles => switch (oidcUser.claims[rolesKey]) {
    final Map<String, dynamic> roles => roles,
    _ => const {},
  };

  bool get isScoreViewer => roles.containsKey(scoreViewerRole);
  bool get isScoreEditor => roles.containsKey(scoreEditorRole);
}
