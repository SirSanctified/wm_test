/// The USD wallet as the JSON has it.
class WalletDto {
  const WalletDto({
    required this.holderFirstName,
    required this.holderLastName,
    required this.currency,
    required this.balanceCents,
    required this.feeCents,
    required this.cardLast4,
    required this.cardExpiry,
  });

  factory WalletDto.fromJson(Map<String, Object?> json) {
    if (json case {
      'holderFirstName': final String holderFirstName,
      'holderLastName': final String holderLastName,
      'currency': final String currency,
      'balanceCents': final int balanceCents,
      'feeCents': final int feeCents,
      'cardLast4': final String cardLast4,
      'cardExpiry': final String cardExpiry,
    }) {
      return WalletDto(
        holderFirstName: holderFirstName,
        holderLastName: holderLastName,
        currency: currency,
        balanceCents: balanceCents,
        feeCents: feeCents,
        cardLast4: cardLast4,
        cardExpiry: cardExpiry,
      );
    }
    throw const FormatException('WalletDto: unexpected shape');
  }

  final String holderFirstName;
  final String holderLastName;
  final String currency;
  final int balanceCents;
  final int feeCents;
  final String cardLast4;
  final String cardExpiry;
}

/// Tendai's USD wallet: the balance, the transfer fee, and the Wiremit Visa
/// debit card that spends from it.
///
/// There's no exchange rate: the wallet holds US dollars and transfers are
/// sent in US dollars, so nothing is converted.
final class Wallet {
  const Wallet({
    required this.holderFirstName,
    required this.holderLastName,
    required this.balanceCents,
    required this.feeCents,
    required this.cardLast4,
    required this.cardExpiry,
  });

  final String holderFirstName;
  final String holderLastName;

  /// In US cents.
  final int balanceCents;

  /// The flat fee per transfer, in US cents.
  final int feeCents;
  final String cardLast4;

  /// As printed on the card: "08/29".
  final String cardExpiry;

  /// "TM".
  String get initials => [holderFirstName, holderLastName]
      .where((name) => name.isNotEmpty)
      .map((name) => name[0].toUpperCase())
      .join();

  @override
  bool operator ==(Object other) =>
      other is Wallet &&
      other.holderFirstName == holderFirstName &&
      other.holderLastName == holderLastName &&
      other.balanceCents == balanceCents &&
      other.feeCents == feeCents &&
      other.cardLast4 == cardLast4 &&
      other.cardExpiry == cardExpiry;

  @override
  int get hashCode => Object.hash(
    holderFirstName,
    holderLastName,
    balanceCents,
    feeCents,
    cardLast4,
    cardExpiry,
  );
}

extension WalletDtoMapping on WalletDto {
  Wallet toDomain() {
    if (currency != 'USD') {
      throw FormatException('Expected a USD wallet, got $currency');
    }
    return Wallet(
      holderFirstName: holderFirstName,
      holderLastName: holderLastName,
      balanceCents: balanceCents,
      feeCents: feeCents,
      cardLast4: cardLast4,
      cardExpiry: cardExpiry,
    );
  }
}
