import 'package:async/async.dart';
import 'package:oidc/oidc.dart';

class RetryableOidcUserManager({
  required super.discoveryDocumentUri,
  required super.clientCredentials,
  required super.store,
  required super.settings,
}) extends OidcUserManager {
  this : super.lazy();

  @override
  Future<void> init() async {
    try {
      await super.init();
    } catch (_) {
      initMemoizer = AsyncMemoizer();
      rethrow;
    }
  }
}
