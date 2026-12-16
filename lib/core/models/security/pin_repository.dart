import 'dart:async';

import '../../validators/pin_rules.dart';
import 'pin_hasher.dart';
import 'secret_store.dart';

/// Everything the app may do with a PIN. Screens and blocs depend on this
/// interface; tests pass a fake.
abstract interface class PinRepository {
  Future<bool> hasPin();

  /// Whether a PIN exists: the current answer first, then every change.
  /// AuthBloc listens to this, so creating a PIN signs the person in without
  /// Create PIN knowing AuthBloc exists.
  Stream<bool> hasPinChanges();

  /// Hashes [pin] and stores the record. Throws if storage fails.
  Future<void> savePin(String pin);

  Future<bool> checkPin(String pin);

  /// Removes the PIN record: signing out of this phone.
  Future<void> deletePin();
}

/// The real repository: hashes with [PinHasher] and keeps the record in a
/// [SecretStore]. Wrong-PIN lockout comes with the unlock screen.
class SecurePinRepository implements PinRepository {
  SecurePinRepository(this._store, {this._hasher = const PinHasher()});

  final SecretStore _store;
  final PinHasher _hasher;
  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  static const String _recordKey = 'security.pin_record';

  @override
  Future<bool> hasPin() async => (await _store.read(_recordKey)) != null;

  @override
  Stream<bool> hasPinChanges() async* {
    yield await hasPin();
    yield* _changes.stream;
  }

  @override
  Future<void> savePin(String pin) async {
    if (!PinRules.isValidFormat(pin)) {
      throw ArgumentError('A PIN is exactly ${PinRules.length} digits.');
    }
    final record = await _hasher.hash(pin);
    await _store.write(_recordKey, record.toJson());
    _changes.add(true);
  }

  @override
  Future<bool> checkPin(String pin) async {
    final raw = await _store.read(_recordKey);
    if (raw == null) return false;
    return _hasher.verify(pin, PinRecord.fromJson(raw));
  }

  @override
  Future<void> deletePin() async {
    await _store.delete(_recordKey);
    _changes.add(false);
  }
}

/// The practice app has no Create PIN screen yet, so main saves this PIN on
/// the first run, and screens that ask for the PIN say what it is. Remove
/// both once onboarding creates a real one.
abstract final class PracticePin {
  static const String value = '246810';

  /// Saves [value] unless a PIN already exists, so a PIN set some other way
  /// is never replaced.
  static Future<void> ensure(PinRepository pins) async {
    if (!await pins.hasPin()) await pins.savePin(value);
  }
}
