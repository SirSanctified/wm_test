import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';
import 'wm_panel.dart';

/// One tip on a failure page: what to do, and why if it helps.
class WmTip {
  const WmTip(this.title, {required this.icon, this.detail});

  final String title;
  final String? detail;
  final IconData icon;
}

/// What to do next, after something didn't work: tips with round icons in
/// a panel, and a footnote with the codes for support. The transfer-failed
/// and card-failed designs share it.
class WmTipList extends StatelessWidget {
  const WmTipList({required this.tips, this.footnote, super.key});

  final List<WmTip> tips;

  /// Like "Error NET-504 · Ref RWZ-8F3K-29QD". Selectable, so it can be
  /// pasted into a message to support.
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    return Column(
      children: [
        WmPanel(
          child: Column(
            children: [
              for (var i = 0; i < tips.length; i++) ...[
                if (i > 0) Divider(height: 1, color: t.line),
                _TipRow(tip: tips[i]),
              ],
            ],
          ),
        ),
        if (footnote case final footnote?) ...[
          const SizedBox(height: WmSize.sm),
          SelectableText(
            footnote,
            textAlign: TextAlign.center,
            style: WmType.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: t.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.tip});

  final WmTip tip;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: WmSize.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(tip.icon, size: 18, color: t.primary),
              ),
            ),
            const SizedBox(width: WmSize.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tip.title,
                    style: WmType.body.copyWith(
                      fontWeight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  if (tip.detail case final detail?) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: WmType.body.copyWith(
                        fontWeight: FontWeight.w500,
                        color: t.text,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
