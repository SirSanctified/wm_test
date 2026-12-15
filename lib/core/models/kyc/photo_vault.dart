import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

import '../security/secret_store.dart';
import 'kyc_models.dart';

/// Keeps identity photos encrypted on the phone, and deletes them.
abstract interface class PhotoVault {
  /// With [deleteOriginal] (the default), the unencrypted file is deleted
  /// whatever happens: right for the camera's file and file_picker's copy
  /// on phones. Pass false for the person's own file, as on desktop.
  Future<PhotoRef> storeFile(String plainPath, {bool deleteOriginal = true});

  /// Bytes already in memory, such as the bundled sample document (Phase 4).
  Future<PhotoRef> storeBytes(List<int> bytes);

  /// Decrypts a stored photo, for the Review thumbnails.
  Future<List<int>> read(PhotoRef ref);

  Future<void> delete(PhotoRef ref);

  /// Deletes every stored photo: the start-up sweep for leftovers from an
  /// app that was killed mid-flow.
  Future<void> deleteAll();
}

/// AES-256-GCM, with the key in secure storage.
///
/// GCM both hides the photo and detects tampering: a changed file fails to
/// decrypt instead of producing a corrupt image. Each photo gets a fresh
/// random nonce, stored at the front of its file.
///
/// path_provider isn't on the allowed package list, so encrypted files go
/// beside the camera's own file (the app's private cache), and that folder is
/// remembered for the start-up sweep.
class AesGcmPhotoVault implements PhotoVault {
  AesGcmPhotoVault(this._store, {required this.folder});

  final SecretStore _store;

  /// Belongs to the vault alone. Tests pass a temporary folder.
  final Directory folder;

  final AesGcm _aes = AesGcm.with256bits();

  static const String _keyName = 'kyc.photo_key';
  static const String _prefix = 'rwizi_';
  static const String _extension = '.rwenc';

  Future<SecretKey>? _key;

  /// Cached, so two photos saved at once can't create two different keys.
  Future<SecretKey> _secretKey() => _key ??= _loadOrCreateKey();

  @override
  Future<PhotoRef> storeFile(
    String plainPath, {
    bool deleteOriginal = true,
  }) async {
    final plain = File(plainPath);
    try {
      return await storeBytes(await plain.readAsBytes());
    } finally {
      // Never leave an unencrypted copy behind, even when encrypting failed.
      if (deleteOriginal && await plain.exists()) await plain.delete();
    }
  }

  @override
  Future<PhotoRef> storeBytes(List<int> bytes) async {
    final box = await _aes.encrypt(bytes, secretKey: await _secretKey());
    await folder.create(recursive: true); // does nothing if it exists
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final file = File('${folder.path}/$_prefix$stamp$_extension');
    await file.writeAsBytes(box.concatenation(), flush: true);
    return PhotoRef(file.path);
  }

  @override
  Future<void> deleteAll() async {
    if (!await folder.exists()) return;
    await for (final entity in folder.list()) {
      final name = entity.uri.pathSegments.last;
      // Only the vault's own files, in case the folder is ever shared.
      if (entity is File &&
          name.startsWith(_prefix) &&
          name.endsWith(_extension)) {
        await entity.delete();
      }
    }
  }

  Future<SecretKey> _loadOrCreateKey() async {
    final saved = await _store.read(_keyName);
    if (saved != null) return SecretKeyData(base64Decode(saved));
    final key = await _aes.newSecretKey();
    await _store.write(_keyName, base64Encode(await key.extractBytes()));
    return key;
  }

  @override
  Future<List<int>> read(PhotoRef ref) async {
    final data = await File(ref.path).readAsBytes();
    final box = SecretBox.fromConcatenation(
      data,
      nonceLength: _aes.nonceLength,
      macLength: _aes.macAlgorithm.macLength,
    );
    // Throws SecretBoxAuthenticationError if the file was changed.
    return _aes.decrypt(box, secretKey: await _secretKey());
  }

  @override
  Future<void> delete(PhotoRef ref) async {
    final file = File(ref.path);
    if (await file.exists()) await file.delete();
  }
}
