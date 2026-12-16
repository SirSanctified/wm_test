import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// What the phone unlocks with, in the app's own words.
enum BiometricKind { face, fingerprint }

extension BiometricText on BiometricKind {
  /// "Face ID" or "Touch ID" on Apple devices; "face unlock" or
  /// "fingerprint" on Android. Apple's names only on Apple devices.
  String get label => switch ((this, _apple)) {
    (BiometricKind.face, true) => 'Face ID',
    (BiometricKind.fingerprint, true) => 'Touch ID',
    (BiometricKind.face, false) => 'face unlock',
    (BiometricKind.fingerprint, false) => 'fingerprint',
  };

  static bool get _apple =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

/// Screens and blocs depend on this, not on local_auth, so tests and
/// simulators without biometrics can pass a fake.
abstract interface class BiometricService {
  /// What this phone can unlock with, or null when it has no biometrics
  /// set up (or none at all).
  Future<BiometricKind?> available();

  /// Shows the system prompt. True only when the person passed it;
  /// cancelling, failing or a lockout all give false.
  Future<bool> authenticate(String reason);
}

class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<BiometricKind?> available() async {
    if (kIsWeb) return null;
    try {
      if (!await _auth.canCheckBiometrics) return null;
      // Enrolled ones only: hardware with nothing set up gives an empty list.
      final enrolled = await _auth.getAvailableBiometrics();
      if (enrolled.isEmpty) return null;
      // Android often reports only "strong" or "weak", so anything but a
      // face counts as a fingerprint, which is what most Android phones use.
      return enrolled.contains(BiometricType.face)
          ? BiometricKind.face
          : BiometricKind.fingerprint;
    } on Exception catch (error) {
      _log('Biometric check failed', error);
      return null;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        // No fallback to the phone's passcode: Wiremit has its own PIN.
        biometricOnly: true,
        // If the system cancels the prompt because the app went to the
        // background, show it again when the app comes back.
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException catch (error) {
      // Lockouts, no enrolment, and the person cancelling all land here.
      // The PIN keypad is always there, so false is enough.
      _log('Biometric prompt ended: ${error.code}', error);
      return false;
    } on Exception catch (error) {
      _log('Biometric prompt failed', error);
      return false;
    }
  }

  static void _log(String message, Object error) =>
      developer.log(message, name: 'biometrics', error: error, level: 900);
}
