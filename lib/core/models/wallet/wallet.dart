/// The USD wallet as the JSON has it.
class WalletDto {
  const WalletDto({
    required this.holderFirstName,
    required this.holderLastName,
    required this.currency,
    required this.balanceCents,
    required this.rate,
    required this.feeCents,
    required this.cardLast4,
  });

  factory WalletDto.fromJson(Map<String, Object?> json) {
    if (json case {
      'holderFirstName': final String holderFirstName,
      'holderLastName': final String holderLastName,
      'currency': final String currency,
      'balanceCents': final int balanceCents,
      'rate': final String rate,
      'feeCents': final int feeCents,
      'cardLast4': final String cardLast4,
    }) {
      return WalletDto(
        holderFirstName: holderFirstName,
        holderLastName: holderLastName,
        currency: currency,
        balanceCents: balanceCents,
        rate: rate,
        feeCents: feeCents,
        cardLast4: cardLast4,
      );
    }
    throw const FormatException('WalletDto: unexpected shape');
  }

  final String holderFirstName;
  final String holderLastName;
  final String currency;
  final int balanceCents;
  final String rate;
  final int feeCents;
  final String cardLast4;
}

/// Tendai's USD wallet: the balance, today's rate and fee, and the Wiremit
/// debit card that spends from it.
final class Wallet {
  const Wallet({
    required this.holderFirstName,
    required this.holderLastName,
    required this.balanceCents,
    required this.rate,
    required this.feeCents,
    required this.cardLast4,
  });

  final String holderFirstName;
  final String holderLastName;
  final int balanceCents;

  /// Today's USD rate, like "1.2684".
  final String rate;

  /// The flat fee per transfer, in pence.
  final int feeCents;
  final String cardLast4;

  int get balanceUsdCents => balanceCents;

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
      other.rate == rate &&
      other.feeCents == feeCents &&
      other.cardLast4 == cardLast4;

  @override
  int get hashCode => Object.hash(
    holderFirstName,
    holderLastName,
    balanceCents,
    rate,
    feeCents,
    cardLast4,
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
      rate: rate,
      feeCents: feeCents,
      cardLast4: cardLast4,
    );
  }
}
