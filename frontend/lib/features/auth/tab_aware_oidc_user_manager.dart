import 'dart:async';
import 'dart:convert';

import 'package:oidc/oidc.dart';
import 'package:score/features/auth/retryable_oidc_user_manager.dart';
import 'package:score/features/auth/tab_lock.dart';

class TabAwareOidcUserManager({
  required super.discoveryDocumentUri,
  required super.clientCredentials,
  required super.store,
  required super.settings,
}) extends RetryableOidcUserManager {
  static const _sessionLock = 'score-oidc-session';

  @override
  Future<String?> getAccessToken({
    Duration minValidity = const Duration(seconds: 30),
    bool forceRefresh = false,
  }) {
    return underTabLock(_sessionLock, () async {
      await _takeOverSessionOfOtherTabs();
      return await super.getAccessToken(
        minValidity: minValidity,
        forceRefresh: forceRefresh,
      );
    });
  }

  @override
  Future<void> handleTokenExpiring(OidcToken event) {
    return underTabLock(_sessionLock, () async {
      await _takeOverSessionOfOtherTabs();
      if (currentUser?.token.refreshToken != event.refreshToken) {
        return;
      }
      await super.handleTokenExpiring(event);
    });
  }

  @override
  void handleTokenExpired(OidcToken event) {
    unawaited(
      underTabLock(_sessionLock, () async {
        await _takeOverSessionOfOtherTabs();
        if (currentUser?.token.refreshToken != event.refreshToken) {
          return;
        }
        super.handleTokenExpired(event);
      }),
    );
  }

  Future<void> _takeOverSessionOfOtherTabs() async {
    if (!didInit) {
      return;
    }
    final stored = await store.get(
      OidcStoreNamespace.secureTokens,
      key: OidcConstants_Store.currentToken,
      managerId: id,
    );
    final current = currentUser;
    if (stored == null) {
      if (current != null) {
        await forgetUser();
      }
      return;
    }
    final token = OidcToken.fromJson(
      jsonDecode(stored) as Map<String, dynamic>,
    );
    if (current != null && token.refreshToken == current.token.refreshToken) {
      return;
    }
    await loadCachedTokens();
  }
}
