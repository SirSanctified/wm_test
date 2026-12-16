import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';

/// One dot per PIN digit: filled for each digit typed, red after a mistake.
/// It shows how many digits are in, never which ones.
class WmPinDots extends StatelessWidget {
  const WmPinDots({
    required this.filled,
    this.length = 6,
    this.hasError = false,
    super.key,
  }) : assert(filled >= 0 && filled <= length);

  final int filled;
  final int length;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final mark = hasError ? t.error : t.primary;
    // outline, not the design's pale switchOff: an empty dot is the only
    // sign of how many digits remain, so it needs 3:1.
    final empty = hasError ? t.error : t.outline;

    return Semantics(
      label: '$filled of $length digits entered',
      liveRegion: true, // announced as each digit goes in
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: WmSize.md,
        children: [
          for (var i = 0; i < length; i++)
            AnimatedContainer(
              duration: WmMotion.of(context),
              curve: WmMotion.curve,
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? mark : Colors.transparent,
                border: i < filled ? null : Border.all(color: empty, width: 2),
              ),
            ),
        ],
      ),
    );
  }
}
