/// The activity feature's DTOs: the transactions JSON, typed but not yet
/// interpreted. Times and the rate stay strings here; the mapper turns them
/// into domain models.
library;

import 'transaction.dart';

class TransactionsResponseDto {
  const TransactionsResponseDto({
    required this.generatedAt,
    required this.transactions,
  });

  factory TransactionsResponseDto.fromJson(Map<String, Object?> json) {
    if (json case {
      'generatedAt': final String generatedAt,
      'transactions': final List<Object?> transactions,
    }) {
      return TransactionsResponseDto(
        generatedAt: generatedAt,
        transactions: _listOf(transactions, TransactionDto.fromJson),
      );
    }
    throw const FormatException('TransactionsResponseDto: unexpected shape');
  }

  /// When the mock data was made; the mock shifts every time by
  /// now - generatedAt so the newest record stays "Today".
  final String generatedAt;
  final List<TransactionDto> transactions;
}

/// One row of activity. Sealed: a transfer always has its recipient and a
/// top-up always has its card, and a switch over the two is exhaustive.
sealed class TransactionDto {
  const TransactionDto({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.reference,
    this.failure,
  });

  /// The "type" key picks the subclass. Optional keys are read outside the
  /// patterns, because a map pattern only matches when every key it lists
  /// is present.
  factory TransactionDto.fromJson(Map<String, Object?> json) {
    if (json case {
      'id': final String id,
      'status': final String statusName,
      'createdAt': final String createdAt,
      'reference': final String reference,
    }) {
      final status = TransactionStatus.values.parse(statusName, 'status');
      final failure = _optionalObject(json['failure'], FailureDto.fromJson);

      return switch (json) {
        {
          'type': 'transfer',
          'recipient': final Map<String, Object?> recipient,
          'sendCents': final int sendCents,
          'feeCents': final int feeCents,
          'totalCents': final int totalCents,
          'rate': final String rate,
          'receiveCents': final int receiveCents,
          'events': final List<Object?> events,
        } =>
          TransferDto(
            id: id,
            status: status,
            createdAt: createdAt,
            reference: reference,
            failure: failure,
            recipient: RecipientDto.fromJson(recipient),
            sendCents: sendCents,
            feeCents: feeCents,
            totalCents: totalCents,
            rate: rate,
            receiveCents: receiveCents,
            events: _listOf(events, EventDto.fromJson),
            note: json['note'] as String?,
            expectedBy: json['expectedBy'] as String?,
          ),
        {
          'type': 'topUp',
          'amountCents': final int amountCents,
          'card': final Map<String, Object?> card,
        } =>
          TopUpDto(
            id: id,
            status: status,
            createdAt: createdAt,
            reference: reference,
            failure: failure,
            amountCents: amountCents,
            card: CardDto.fromJson(card),
          ),
        _ => throw FormatException('TransactionDto $id: unexpected shape'),
      };
    }
    throw const FormatException('TransactionDto: missing id, status or dates');
  }

  final String id;
  final TransactionStatus status;
  final String createdAt;
  final String reference;

  /// Present only when [status] is failed.
  final FailureDto? failure;
}

final class TransferDto extends TransactionDto {
  const TransferDto({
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

  final RecipientDto recipient;

  /// What the recipient is sent, in pence.
  final int sendCents;
  final int feeCents;

  /// What left the balance: send plus fee.
  final int totalCents;

  /// GBP to USD, like "1.2684". A string, so it's never rounded by a double.
  final String rate;

  /// What the recipient gets, in US cents.
  final int receiveCents;

  /// The status timeline, oldest first.
  final List<EventDto> events;
  final String? note;

  /// Present only while processing.
  final String? expectedBy;
}

final class TopUpDto extends TransactionDto {
  const TopUpDto({
    required super.id,
    required super.status,
    required super.createdAt,
    required super.reference,
    super.failure,
    required this.amountCents,
    required this.card,
  });

  final int amountCents;
  final CardDto card;
}

class RecipientDto {
  const RecipientDto({
    required this.id,
    required this.name,
    required this.kind,
    required this.payoutMethod,
    this.nickname,
    this.institution,
    this.accountLast4,
    this.city,
  });

  factory RecipientDto.fromJson(Map<String, Object?> json) {
    if (json case {
      'id': final String id,
      'name': final String name,
      'kind': final String kind,
      'payoutMethod': final String payoutMethod,
    }) {
      return RecipientDto(
        id: id,
        name: name,
        kind: RecipientKind.values.parse(kind, 'recipient kind'),
        payoutMethod: PayoutMethod.values.parse(payoutMethod, 'payout method'),
        nickname: json['nickname'] as String?,
        institution: json['institution'] as String?,
        accountLast4: json['accountLast4'] as String?,
        city: json['city'] as String?,
      );
    }
    throw FormatException('RecipientDto ${json['id']}: unexpected shape');
  }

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
}

class EventDto {
  const EventDto({required this.type, required this.at});

  factory EventDto.fromJson(Map<String, Object?> json) {
    if (json case {'type': final String type, 'at': final String at}) {
      return EventDto(type: EventType.values.parse(type, 'event type'), at: at);
    }
    throw const FormatException('EventDto: unexpected shape');
  }

  final EventType type;
  final String at;
}

class CardDto {
  const CardDto({required this.brand, required this.last4});

  factory CardDto.fromJson(Map<String, Object?> json) {
    if (json case {'brand': final String brand, 'last4': final String last4}) {
      return CardDto(brand: brand, last4: last4);
    }
    throw const FormatException('CardDto: unexpected shape');
  }

  /// "visa" or "mastercard".
  final String brand;
  final String last4;
}

class FailureDto {
  const FailureDto({required this.code, required this.message});

  factory FailureDto.fromJson(Map<String, Object?> json) {
    if (json case {
      'code': final String code,
      'message': final String message,
    }) {
      return FailureDto(code: code, message: message);
    }
    throw const FormatException('FailureDto: unexpected shape');
  }

  /// For logic, like "cardDeclined".
  final String code;

  /// For people.
  final String message;
}

/// jsonDecode gives a `List<dynamic>`, so the elements are checked one by one.
List<T> _listOf<T>(
  List<Object?> items,
  T Function(Map<String, Object?> json) fromJson,
) => [
  for (final item in items)
    if (item is Map<String, Object?>)
      fromJson(item)
    else
      throw const FormatException('Expected a list of objects'),
];

/// An optional nested object: absent or null is fine, anything else must be
/// an object.
T? _optionalObject<T>(
  Object? value,
  T Function(Map<String, Object?> json) fromJson,
) => switch (value) {
  null => null,
  final Map<String, Object?> map => fromJson(map),
  _ => throw const FormatException('Expected an object'),
};

extension _ParseByName<T extends Enum> on List<T> {
  /// Like `values.byName`, but an unknown name is a FormatException like
  /// every other bad shape, rather than an ArgumentError.
  T parse(String name, String field) {
    for (final value in this) {
      if (value.name == name) return value;
    }
    throw FormatException('Unknown $field "$name"');
  }
}
