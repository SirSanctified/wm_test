import 'package:material_ui/material_ui.dart';
import 'package:wm_test/core/models/activity/transaction.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../transaction_row.dart';

/// One transaction in a list: avatar, who and how, amount and status.
///
/// Everything it shows is already in [row], so build() only lays it out.
/// Screen readers hear the row as one sentence ([TransactionRow.semanticsLabel])
/// instead of six separate pieces.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.row,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.symmetric(vertical: 10),
    super.key,
  });

  final TransactionRow row;

  /// The row whose details are open beside the list (tablets). Screen
  /// readers hear "selected".
  final bool selected;

  /// Inside the tap area, so on a card the ripple reaches the edges.
  final EdgeInsetsGeometry padding;

  /// Opens the transfer details. Null makes the row plain text.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    // A void amount is marked by its strikethrough and Failed chip, so it can
    // stay readable: textSecondary, not a faded text colour.
    final amountColor = row.isVoid
        ? tokens.textSecondary
        : row.isCredit
        ? tokens.successText
        : tokens.text;

    final content = Padding(
      padding: padding,
      child: Row(
        children: [
          TransactionAvatar(
            avatar: row.avatar,
            palette: row.palette,
            initials: row.initials,
          ),
          const SizedBox(width: WmSize.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  row.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WmType.body.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  row.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WmType.caption.copyWith(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: WmSize.xs),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                row.amount,
                style: WmType.body.copyWith(
                  fontWeight: FontWeight.w800,
                  color: amountColor,
                  decoration: row.isVoid ? TextDecoration.lineThrough : null,
                  decorationColor: amountColor,
                ),
              ),
              const SizedBox(height: 3),
              WmStatusPill(label: row.status.label, tone: row.status.tone),
            ],
          ),
        ],
      ),
    );

    // The Semantics node sits outside the InkWell, so the tap action and the
    // sentence land on the same node.
    return Semantics(
      container: true,
      button: onTap != null,
      selected: selected,
      label: row.semanticsLabel,
      child: onTap == null
          ? ExcludeSemantics(child: content)
          : InkWell(
              onTap: onTap,
              child: ExcludeSemantics(child: content),
            ),
    );
  }
}

/// The circle in front of a transaction: initials, a school or an arrow.
/// 40 dp in lists; the details use it bigger.
class TransactionAvatar extends StatelessWidget {
  const TransactionAvatar({
    required this.avatar,
    required this.palette,
    this.initials = '',
    this.size = 40,
    super.key,
  });

  final RowAvatar avatar;
  final RowPalette palette;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final (fill, ink) = switch (palette) {
      // Each ink is the token documented for text on its tint. The bright
      // primary green is a fill only: on Jagged Ice it's about 1.6:1.
      RowPalette.green => (tokens.primaryTint, tokens.primaryText),
      RowPalette.amber => (tokens.warningTint, tokens.warningText),
      RowPalette.neutral => (tokens.surfaceMuted, tokens.textSecondary),
      RowPalette.red => (tokens.errorTint, tokens.errorText),
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: switch (avatar) {
        RowAvatar.initials => Text(
          initials,
          // Two letters must fit the circle at any text size.
          textScaler: TextScaler.noScaling,
          style: WmType.body.copyWith(
            fontSize: size * 0.32,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        RowAvatar.school => Icon(
          Icons.school_outlined,
          size: size * 0.47,
          color: ink,
        ),
        // Money coming in: an arrow pointing down into the balance.
        RowAvatar.topUp => Icon(
          Icons.arrow_downward_rounded,
          size: size * 0.47,
          color: ink,
        ),
      },
    );
  }
}

/// Which colour a status chip uses. Public so the details can use it too.
extension TransactionStatusTone on TransactionStatus {
  WmTone get tone => switch (this) {
    TransactionStatus.completed => WmTone.success,
    TransactionStatus.processing => WmTone.warning,
    TransactionStatus.failed => WmTone.error,
  };
}
