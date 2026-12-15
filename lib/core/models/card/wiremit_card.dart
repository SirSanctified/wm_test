/// The wallet apps that can hold a payment card. Names for the screen live
/// in the app (see PhoneWalletText), so rw_core stays free of wording.
enum PhoneWallet { apple, google }

/// The Wiremit debit card that spends from the USD balance.
///
/// Not PaymentCard: that's the person's own bank card, used to top up.
final class WiremitCard {
  const WiremitCard({
    required this.last4,
    required this.holderName,
    this.frozen = false,
    this.inWallet = false,
  });

  final String last4;

  /// As printed on the card: "Rudo Moyo".
  final String holderName;

  /// Frozen cards decline every payment, including from a phone wallet.
  final bool frozen;

  /// Whether this phone's wallet holds the card.
  final bool inWallet;

  WiremitCard copyWith({bool? frozen, bool? inWallet}) {
    return WiremitCard(
      last4: last4,
      holderName: holderName,
      frozen: frozen ?? this.frozen,
      inWallet: inWallet ?? this.inWallet,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WiremitCard &&
      other.last4 == last4 &&
      other.holderName == holderName &&
      other.frozen == frozen &&
      other.inWallet == inWallet;

  @override
  int get hashCode => Object.hash(last4, holderName, frozen, inWallet);

  @override
  String toString() =>
      'WiremitCard(•• $last4, frozen: $frozen, inWallet: $inWallet)';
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
