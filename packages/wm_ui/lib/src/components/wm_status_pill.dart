import 'package:material_ui/material_ui.dart';

import '../theme/wm_type.dart';
import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';

/// A small status chip: "Completed", "In review", "Not in wallet".
///
/// It only knows a tone, not what the status means; each caller maps its own
/// status onto an WmTone. (Move it into rw_ui as WmStatusChip whenever you
/// like: nothing in it is app-specific.)
class WmStatusPill extends StatelessWidget {
  const WmStatusPill({required this.label, required this.tone, super.key});

  final String label;
  final WmTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = WmTokens.of(context).tone(tone);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(WmRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: WmSize.xs, vertical: 3),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: WmType.caption.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: colors.onTint,
          ),
        ),
      ),
    );
  }
}
