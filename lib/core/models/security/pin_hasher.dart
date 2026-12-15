import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// What gets stored instead of the PIN: a random salt and the PBKDF2 hash
/// of the PIN with that salt. The PIN itself is never written anywhere.
class PinRecord {
  const PinRecord({
    required this.salt,
    required this.hash,
    required this.iterations,
  });

  /// Saved with the record so a stored PIN can still be checked after the
  /// algorithm or iteration count changes in a later version.
  static const String algorithm = 'pbkdf2-hmac-sha256';

  final List<int> salt;
  final List<int> hash;
  final int iterations;

  String toJson() => jsonEncode(<String, Object>{
    'v': 1,
    'alg': algorithm,
    'iterations': iterations,
    'salt': base64Encode(salt),
    'hash': base64Encode(hash),
  });

  factory PinRecord.fromJson(String source) {
    final map = jsonDecode(source) as Map<String, dynamic>;
    if (map['alg'] != algorithm) {
      throw FormatException('Unknown PIN algorithm: ${map['alg']}');
    }
    return PinRecord(
      salt: base64Decode(map['salt'] as String),
      hash: base64Decode(map['hash'] as String),
      iterations: map['iterations'] as int,
    );
  }
}

/// Turns a PIN into a [PinRecord] and checks a PIN against one.
///
/// PBKDF2 with HMAC-SHA256 and 600,000 iterations, OWASP's current figure.
/// The iterations are the point: each guess costs an attacker the same
/// work, which makes trying all million six-digit PINs slow.
class PinHasher {
  /// [iterations] is lowered only in tests, where speed matters more.
  const PinHasher({this.iterations = 600000});

  final int iterations;

  static const int _saltLength = 16;
  static final Random _random = Random.secure();

  Future<PinRecord> hash(String pin) async {
    // A fresh random salt per PIN, so two people with the same PIN get
    // different hashes, and precomputed tables are useless.
    final salt = List<int>.generate(_saltLength, (_) => _random.nextInt(256));
    final hash = await _derive(pin, salt, iterations);
    return PinRecord(salt: salt, hash: hash, iterations: iterations);
  }

  Future<bool> verify(String pin, PinRecord record) async {
    final candidate = await _derive(pin, record.salt, record.iterations);
    return _constantTimeEquals(candidate, record.hash);
  }

  /// 600,000 rounds take around a second on a phone. Running them in a
  /// separate isolate keeps the UI drawing frames meanwhile. The closure only
  /// captures plain values (a string, a list, an int), which can be sent to
  /// another isolate.
  static Future<List<int>> _derive(String pin, List<int> salt, int iterations) {
    return Isolate.run(() async {
      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      );
      final key = await pbkdf2.deriveKeyFromPassword(
        password: pin,
        nonce: salt,
      );
      return key.extractBytes();
    });
  }

  /// Compares every byte even after a difference is found, so the time
  /// taken doesn't reveal how much of the hash matched.
  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}
