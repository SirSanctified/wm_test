/// The wallet apps that can hold a payment card. Names for the screen live
/// in the app (see PhoneWalletText), so the models stay free of wording.
enum PhoneWallet { apple, google }

/// The kinds of payment the person can switch off without freezing the
/// whole card.
enum CardControl {
  /// Tapping the card, or a phone wallet, at a till.
  contactless,

  /// Typing the card number into a website or app.
  online,
}

/// The Wiremit Visa debit card that spends from the USD balance.
///
/// Not PaymentCard: that's the person's own bank card, used to top up.
/// The full number and CVV aren't here: see [CardDetails].
final class WiremitCard {
  const WiremitCard({
    required this.last4,
    required this.holderName,
    required this.expiry,
    this.frozen = false,
    this.inWallet = false,
    this.contactless = true,
    this.online = true,
  });

  final String last4;

  /// As printed on the card: "Rudo Moyo".
  final String holderName;

  /// As printed on the card: "08/29".
  final String expiry;

  /// Frozen cards decline every payment, including from a phone wallet.
  final bool frozen;

  /// Whether this phone's wallet holds the card.
  final bool inWallet;

  /// Whether contactless payments go through. Freezing overrides it.
  final bool contactless;

  /// Whether online payments go through. Freezing overrides it.
  final bool online;

  bool allows(CardControl control) => switch (control) {
    CardControl.contactless => contactless,
    CardControl.online => online,
  };

  WiremitCard copyWith({
    bool? frozen,
    bool? inWallet,
    bool? contactless,
    bool? online,
  }) {
    return WiremitCard(
      last4: last4,
      holderName: holderName,
      expiry: expiry,
      frozen: frozen ?? this.frozen,
      inWallet: inWallet ?? this.inWallet,
      contactless: contactless ?? this.contactless,
      online: online ?? this.online,
    );
  }

  /// The same card with [control] switched on or off.
  WiremitCard withControl(CardControl control, bool on) => switch (control) {
    CardControl.contactless => copyWith(contactless: on),
    CardControl.online => copyWith(online: on),
  };

  @override
  bool operator ==(Object other) =>
      other is WiremitCard &&
      other.last4 == last4 &&
      other.holderName == holderName &&
      other.expiry == expiry &&
      other.frozen == frozen &&
      other.inWallet == inWallet &&
      other.contactless == contactless &&
      other.online == online;

  @override
  int get hashCode => Object.hash(
    last4,
    holderName,
    expiry,
    frozen,
    inWallet,
    contactless,
    online,
  );

  @override
  String toString() =>
      'WiremitCard(•• $last4, frozen: $frozen, inWallet: $inWallet, '
      'contactless: $contactless, online: $online)';
}

/// The full card number and CVV, shown only after the PIN, and only for as
/// long as the screen asks. Never kept in a bloc's state, where it would be
/// logged, and never printed.
final class CardDetails {
  const CardDetails({required this.number, required this.cvv});

  /// In groups of four: "4000 1200 0004 4147".
  final String number;
  final String cvv;

  @override
  String toString() => 'CardDetails(hidden)';
}

/// What the phone's wallet said. An expected outcome, so a value the
/// screen must handle rather than an exception (as with TransferResult).
sealed class WalletAddResult {
  const WalletAddResult();
}

final class WalletAdded extends WalletAddResult {
  const WalletAdded();
}

final class WalletAddFailed extends WalletAddResult {
  const WalletAddFailed(this.code);

  /// The wallet didn't answer in time.
  static const String noAnswer = 'WAL-502';

  /// For the failure page and support calls.
  final String code;
}
