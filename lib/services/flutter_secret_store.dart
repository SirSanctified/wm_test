import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/models/security/secret_store.dart';

/// rw_core's SecretStore, backed by the iOS Keychain and Android's Keystore.
/// The only file that knows flutter_secure_storage exists for PINs.
class FlutterSecretStore implements SecretStore {
  const FlutterSecretStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
