import 'package:flutter/foundation.dart';
import 'package:wm_test/core/models/activity/transaction.dart';
import 'package:wm_test/core/models/format/formats.dart';

/// What the avatar circle shows.
enum RowAvatar { initials, school, topUp }

/// The avatar's colour. Chosen by payout method, so people paid the same way
/// share a colour: apricot for mobile wallets, teal for banks, sand for cash
/// pickup, blue for schools.
enum RowPalette { green, amber, red, neutral }

/// One transaction, ready to draw: every string is built here, once, when
/// the data arrives, so scrolling never formats money or dates in build().
/// Home's recent activity and the Activity list both use it.
@immutable
final class TransactionRow {
  const TransactionRow({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.status,
    required this.avatar,
    required this.palette,
    required this.semanticsLabel,
    this.initials = '',
    this.isCredit = false,
  });

  /// [now] is the local time the rows are built at, for "Today" and
  /// "Yesterday". [showDay] is false under a day header, where the subtitle
  /// only needs the time: "Mobile wallet · 09:12".
  factory TransactionRow.from(
    Transaction transaction, {
    required DateTime now,
    bool showDay = true,
  }) {
    final local = transaction.createdAt.toLocal();
    final day = Formats.day(local, now: now);
    final when = !showDay
        ? Formats.time(local)
        : day == 'Today'
        ? 'Today, ${Formats.time(local)}'
        : day;
    final spokenDay = Formats.day(local, now: now, long: true);
    final failed = transaction.status == TransactionStatus.failed;
    final status = transaction.status.label.toLowerCase();

    switch (transaction) {
      case Transfer(:final recipient, :final totalCents):
        return TransactionRow(
          id: transaction.id,
          title: recipient.displayName,
          subtitle: [
            _methodLabel(recipient),
            if (failed) 'refunded',
            when,
          ].join(' · '),
          amount: Formats.usd(-totalCents),
          status: transaction.status,
          avatar: recipient.avatarKind,
          initials: recipient.initials,
          palette: recipient.palette,
          semanticsLabel: [
            recipient.nickname ?? recipient.name,
            'sent ${Formats.spokenUSD(totalCents)}',
            if (failed) 'failed and refunded' else status,
            spokenDay,
          ].join(', '),
        );
      case TopUp(:final card, :final amountCents):
        return TransactionRow(
          id: transaction.id,
          title: 'Added money',
          subtitle: '${card.label} · $when',
          amount: Formats.usd(amountCents),
          status: transaction.status,
          avatar: RowAvatar.topUp,
          palette: RowPalette.green,
          isCredit: !failed,
          semanticsLabel: [
            'Added ${Formats.spokenUSD(amountCents)} from '
                '${card.brandName} ending ${card.last4}',
            if (failed) 'declined' else status,
            spokenDay,
          ].join(', '),
        );
    }
  }

  final String id;

  /// "Mum (Rudo Moyo)" or "Added money".
  final String title;

  /// "Mobile wallet · Today, 09:12".
  final String subtitle;

  /// "−£151.99" or "+£500.00".
  final String amount;
  final TransactionStatus status;
  final RowAvatar avatar;
  final RowPalette palette;

  /// "RM". Empty unless [avatar] is initials.
  final String initials;

  /// Money in: the amount shows in green.
  final bool isCredit;

  /// The whole row read as one sentence by screen readers.
  final String semanticsLabel;

  /// Shown struck through: it never left, or it came back.
  bool get isVoid => status == TransactionStatus.failed;

  static String _methodLabel(Recipient recipient) {
    if (recipient.kind == RecipientKind.school) return 'School fees';
    return switch (recipient.payoutMethod) {
      PayoutMethod.mobileWallet => 'Mobile wallet',
      PayoutMethod.bank => 'Bank',
      PayoutMethod.cashPickup => 'Cash pickup',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is TransactionRow &&
      other.id == id &&
      other.title == title &&
      other.subtitle == subtitle &&
      other.amount == amount &&
      other.status == status &&
      other.avatar == avatar &&
      other.palette == palette &&
      other.initials == initials &&
      other.isCredit == isCredit &&
      other.semanticsLabel == semanticsLabel;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subtitle,
    amount,
    status,
    avatar,
    palette,
    initials,
    isCredit,
    semanticsLabel,
  );
}

/// How a recipient looks in a circle. Shared by the transaction rows and
/// the Send screens, so each person keeps one colour everywhere.
extension RecipientLook on Recipient {
  RowAvatar get avatarKind =>
      kind == RecipientKind.school ? RowAvatar.school : RowAvatar.initials;

  RowPalette get palette => kind == RecipientKind.school
      ? RowPalette.neutral
      : switch (payoutMethod) {
          PayoutMethod.mobileWallet => RowPalette.amber,
          PayoutMethod.bank => RowPalette.green,
          PayoutMethod.cashPickup => RowPalette.neutral,
        };
}

extension TransactionStatusLabel on TransactionStatus {
  /// The word on the status chip.
  String get label => switch (this) {
    TransactionStatus.completed => 'Completed',
    TransactionStatus.processing => 'Processing',
    TransactionStatus.failed => 'Failed',
  };
}
