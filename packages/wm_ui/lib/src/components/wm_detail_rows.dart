import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';
import 'wm_panel.dart';

/// One row of [WmDetailRows]: a label on the left, and on the right either
/// [value] as text or any [trailing] widget (a chip, a copy button).
class WmDetailRow {
  const WmDetailRow(
    this.label, {
    this.value,
    this.trailing,
    this.below,
    this.strong = false,
    this.tabular = false,
  }) : assert(
         (value == null) != (trailing == null),
         'Give a value or a trailing widget, not both',
       );

  final String label;
  final String? value;
  final Widget? trailing;

  /// Under the value, right-aligned: the rate lock under the rate.
  final Widget? below;

  /// Bigger and darker, for a total like "You pay".
  final bool strong;

  /// Lines digits up, for amounts and references.
  final bool tabular;
}

/// Label–value rows with hairlines between them, in a panel: the review
/// screen, a receipt, the details on a result page.
class WmDetailRows extends StatelessWidget {
  const WmDetailRows({required this.rows, super.key});

  final List<WmDetailRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    return WmPanel(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: t.line),
            _Row(row: rows[i]),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row});

  final WmDetailRow row;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final strong = row.strong;
    final labelStyle =
        (strong
                ? WmType.body
                : WmType.body.copyWith(fontWeight: FontWeight.w500))
            .copyWith(
              fontSize: strong ? null : 14,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
              color: strong ? t.text : t.textSecondary,
            );
    final valueStyle =
        (strong
                ? WmType.title
                : WmType.body.copyWith(fontWeight: FontWeight.w500))
            .copyWith(
              fontSize: strong ? null : 14,
              fontWeight: FontWeight.w800,
              color: t.text,
              fontFeatures: row.tabular
                  ? const [FontFeature.tabularFigures()]
                  : null,
            );

    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: WmSize.sm),
          child: Row(
            children: [
              Expanded(child: Text(row.label, style: labelStyle)),
              const SizedBox(width: WmSize.sm),
              Flexible(
                flex: 2,
                child: Align(
                  alignment: AlignmentGeometry.centerEnd,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (row.value case final value?)
                        Text(value, textAlign: TextAlign.end, style: valueStyle)
                      else
                        row.trailing!,
                      if (row.below case final below?) ...[
                        const SizedBox(height: WmSize.xs),
                        below,
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
