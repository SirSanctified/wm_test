/// Somewhere to keep small secrets, such as the PIN record.
///
/// rw_core only knows this interface. The app supplies the real one, backed
/// by flutter_secure_storage (the iOS Keychain, Android's Keystore), and
/// tests supply a plain map. That keeps rw_core free of Flutter plugins:
/// the adapter pattern.
abstract interface class SecretStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}
