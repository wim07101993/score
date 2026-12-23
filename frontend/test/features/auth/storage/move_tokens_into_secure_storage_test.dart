import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:score/features/auth/storage/move_tokens_into_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _token = 'oidc.secureTokens.currentToken';

class const _RefusingSecureStorage() extends FlutterSecureStorage {
  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) => throw PlatformException(code: 'no keyring');
}

void main() {
  late SharedPreferencesAsync preferences;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    FlutterSecureStorage.setMockInitialValues({});
    preferences = SharedPreferencesAsync();
    await preferences.setString(_token, '{"refresh_token":"r"}');
    await preferences.setStringList('oidc.keys.secureTokens', [
      'currentToken',
    ]);
    await preferences.setString('oidc.session.nonce', 'n');
  });

  test('a token is moved into the secret store, and nothing else', () async {
    const secureStorage = FlutterSecureStorage();

    await moveTokensIntoSecureStorage(
      preferences: preferences,
      secureStorage: secureStorage,
      logger: Logger('test'),
    );

    expect(await secureStorage.read(key: _token), '{"refresh_token":"r"}');
    expect(await preferences.getString(_token), isNull);
    expect(await preferences.getStringList('oidc.keys.secureTokens'), [
      'currentToken',
    ]);
    expect(await preferences.getString('oidc.session.nonce'), 'n');
  });

  test('a token the secret store refuses stays where it was', () async {
    await moveTokensIntoSecureStorage(
      preferences: preferences,
      secureStorage: const _RefusingSecureStorage(),
      logger: Logger('test'),
    );

    expect(await preferences.getString(_token), '{"refresh_token":"r"}');
  });
}
