/// Why the person is going through OTP and PIN.
enum OnboardingIntent {
  /// A new account: after the PIN comes the identity check.
  signUp,

  /// An existing account on a new or reset phone: after the PIN, the app.
  signIn,
}
