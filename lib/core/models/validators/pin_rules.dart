/// What makes a PIN acceptable.
abstract final class PinRules {
  /// Every Wiremit PIN is exactly this many digits.
  static const int length = 6;

  static final RegExp _sixDigits = RegExp(r'^\d{6}$');

  /// True when [pin] is six digits and nothing else.
  static bool isValidFormat(String pin) => _sixDigits.hasMatch(pin);

  /// True for PINs that are quick to guess: one repeated digit (111111),
  /// a run up or down (123456, 654321) or a well-known pattern.
  ///
  /// The design also warns against a birth year. The app doesn't know the
  /// person's birthday, so that one is advice only.
  static bool isWeak(String pin) {
    if (pin.split('').toSet().length == 1) return true;
    const ascending = '0123456789';
    const descending = '9876543210';
    if (ascending.contains(pin) || descending.contains(pin)) return true;
    return _common.contains(pin);
  }

  static const Set<String> _common = <String>{
    '112233',
    '121212',
    '123123',
    '123321',
    '111222',
    '159753',
    '696969',
  };
}
