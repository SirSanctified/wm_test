/// What the server says about a one-time code.
enum OtpResult {
  /// The right code, in time.
  verified,

  /// Not the code that was sent.
  invalid,

  /// The code that was sent, but too late: a new one is needed.
  expired,
}

/// One-time codes sent by SMS, for steps that need to know it's really the
/// account holder, such as adding the card to a phone wallet.
abstract interface class OtpRepository {
  /// Sends a new code by SMS. Returns the last four digits of the number it
  /// went to, so the screen can say where to look without showing it all.
  Future<String> sendCode();

  /// Checks [code] against the last one sent.
  Future<OtpResult> verify(String code);
}

/// The practice app's codes: 123456 is right, 000000 has expired, and any
/// other code is wrong. Swap in a real API client in app.dart; nothing else
/// changes, because the cubit only knows the interface.
class MockOtpRepository implements OtpRepository {
  const MockOtpRepository({
    this.latency = const Duration(milliseconds: 600),
    this.phoneLast4 = '0123',
  });

  /// So the sending and checking states are visible. Tests pass zero.
  final Duration latency;

  final String phoneLast4;

  static const String rightCode = '123456';
  static const String expiredCode = '000000';

  @override
  Future<String> sendCode() async {
    await Future<void>.delayed(latency);
    return phoneLast4;
  }

  @override
  Future<OtpResult> verify(String code) async {
    await Future<void>.delayed(latency);
    return switch (code) {
      rightCode => OtpResult.verified,
      expiredCode => OtpResult.expired,
      _ => OtpResult.invalid,
    };
  }
}
