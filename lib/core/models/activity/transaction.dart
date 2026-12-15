/// The activity domain: what the app works with once the JSON is parsed.
/// Times are real [DateTime]s in UTC, and money is whole pence and cents.
library;

enum TransactionType { transfer, topUp }

enum TransactionStatus { completed, processing, failed }

enum RecipientKind { person, school }

/// How the recipient receives the money. (How Tendai pays is the card.)
enum PayoutMethod { mobileWallet, bank, cashPickup }

enum EventType {
  paymentReceived,
  converted,
  sentToPartner,
  readyToCollect,
  paidOut,
  failed,
  refunded,
}

/// One row of activity: money sent home, or money added from a card.
///
/// Sealed, so a switch over [Transfer] and [TopUp] is exhaustive, and a
/// transfer can never be missing its recipient.
sealed class Transaction {
  const Transaction({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.reference,
    this.failure,
  });

  final String id;
  final TransactionStatus status;

  /// When it was made, in UTC. Call `toLocal()` to show it.
  final DateTime createdAt;

  /// Quoted to support, like "RWZ-4K7P-11ZM".
  final String reference;

  /// Present only when [status] is failed.
  final TransactionFailure? failure;

  TransactionType get type;

  /// How this moved the GBP balance, in pence: negative for money out.
  /// Zero when it failed, because a failed transfer is refunded and a
  /// declined top-up never arrived.
  int get balanceChangeCents;
}

final class Transfer extends Transaction {
  const Transfer({
    required super.id,
    required super.status,
    required super.createdAt,
    required super.reference,
    super.failure,
    required this.recipient,
    required this.sendCents,
    required this.feeCents,
    required this.totalCents,
    required this.rate,
    required this.receiveCents,
    required this.events,
    this.note,
    this.expectedBy,
  });

  final Recipient recipient;

  /// What the recipient is sent, in pence.
  final int sendCents;
  final int feeCents;

  /// What left the balance: send plus fee.
  final int totalCents;

  /// GBP to USD, like "1.2684". Kept as text: the app shows it and never
  /// recalculates with it, because [receiveCents] is already exact.
  final String rate;

  /// What the recipient gets, in US cents.
  final int receiveCents;

  /// The status timeline, oldest first.
  final List<TransferEvent> events;
  final String? note;

  /// Present only while processing.
  final DateTime? expectedBy;

  @override
  TransactionType get type => TransactionType.transfer;

  @override
  int get balanceChangeCents =>
      status == TransactionStatus.failed ? 0 : -totalCents;
}

final class TopUp extends Transaction {
  const TopUp({
    required super.id,
    required super.status,
    required super.createdAt,
    required super.reference,
    super.failure,
    required this.amountCents,
    required this.card,
  });

  final int amountCents;
  final PaymentCard card;

  @override
  TransactionType get type => TransactionType.topUp;

  @override
  int get balanceChangeCents =>
      status == TransactionStatus.failed ? 0 : amountCents;
}

class Recipient {
  const Recipient({
    required this.id,
    required this.name,
    required this.kind,
    required this.payoutMethod,
    this.nickname,
    this.institution,
    this.accountLast4,
    this.city,
  });

  final String id;
  final String name;
  final RecipientKind kind;
  final PayoutMethod payoutMethod;

  /// What Tendai calls them, like "Mum".
  final String? nickname;

  /// Bank recipients and schools.
  final String? institution;

  /// Bank and mobile wallet recipients.
  final String? accountLast4;

  /// Cash pickup recipients.
  final String? city;

  /// "Mum (Rudo Moyo)", or just the name when there's no nickname.
  String get displayName => switch (nickname) {
    final String nickname => '$nickname ($name)',
    null => name,
  };

  /// "RM" for Rudo Moyo: the first letter of the first two words.
  String get initials => [
    for (final word in name.trim().split(RegExp(r'\s+')).take(2))
      if (word.isNotEmpty) word[0].toUpperCase(),
  ].join();
}

class TransferEvent {
  const TransferEvent({required this.type, required this.at});

  final EventType type;

  /// UTC.
  final DateTime at;
}

class PaymentCard {
  const PaymentCard({required this.brand, required this.last4});

  /// "visa" or "mastercard".
  final String brand;
  final String last4;

  /// "Visa", "Mastercard".
  String get brandName =>
      brand.isEmpty ? 'Card' : brand[0].toUpperCase() + brand.substring(1);

  /// "Visa •• 4417".
  String get label => '$brandName •• $last4';
}

class TransactionFailure {
  const TransactionFailure({required this.code, required this.message});

  /// For logic, like "cardDeclined".
  final String code;

  /// For people.
  final String message;
}
