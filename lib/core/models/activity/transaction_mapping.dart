import 'transaction.dart';
import 'transaction_dto.dart';

/// DTO to domain: parses the times and copies the rest across. The one
/// place that knows both shapes, so a change to the JSON is fixed here.
extension TransactionDtoMapping on TransactionDto {
  /// [shift] moves every time forward. The mock passes now - generatedAt so
  /// seeded data stays recent; a real API passes nothing.
  Transaction toDomain({Duration shift = Duration.zero}) {
    DateTime time(String iso) => DateTime.parse(iso).toUtc().add(shift);
    DateTime? maybeTime(String? iso) => iso == null ? null : time(iso);

    final failure = switch (this.failure) {
      final FailureDto dto => TransactionFailure(
        code: dto.code,
        message: dto.message,
      ),
      null => null,
    };

    return switch (this) {
      final TransferDto dto => Transfer(
        id: dto.id,
        status: dto.status,
        createdAt: time(dto.createdAt),
        reference: dto.reference,
        failure: failure,
        recipient: Recipient(
          id: dto.recipient.id,
          name: dto.recipient.name,
          kind: dto.recipient.kind,
          payoutMethod: dto.recipient.payoutMethod,
          nickname: dto.recipient.nickname,
          institution: dto.recipient.institution,
          accountLast4: dto.recipient.accountLast4,
          city: dto.recipient.city,
        ),
        sendCents: dto.sendCents,
        feeCents: dto.feeCents,
        totalCents: dto.totalCents,
        rate: dto.rate,
        receiveCents: dto.receiveCents,
        events: List<TransferEvent>.unmodifiable([
          for (final event in dto.events)
            TransferEvent(type: event.type, at: time(event.at)),
        ]),
        note: dto.note,
        expectedBy: maybeTime(dto.expectedBy),
      ),
      final TopUpDto dto => TopUp(
        id: dto.id,
        status: dto.status,
        createdAt: time(dto.createdAt),
        reference: dto.reference,
        failure: failure,
        amountCents: dto.amountCents,
        card: PaymentCard(brand: dto.card.brand, last4: dto.card.last4),
      ),
    };
  }
}
