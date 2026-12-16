import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';

/// A whole screen that couldn't load: what went wrong, and Try again.
class WmErrorState extends StatelessWidget {
  const WmErrorState({
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.icon = Icons.cloud_off_outlined,
    super.key,
  });

  final String title;
  final String message;

  /// Null hides the button.
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(WmSize.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: t.errorText),
            const SizedBox(height: WmSize.sm),
            // Read out as soon as the error appears.
            Semantics(
              liveRegion: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: WmType.title.copyWith(
                  fontWeight: FontWeight.w800,
                  color: t.text,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: WmType.body.copyWith(color: t.text),
            ),
            if (onRetry case final onRetry?) ...[
              const SizedBox(height: WmSize.md),
              FilledButton(onPressed: onRetry, child: Text(retryLabel)),
            ],
          ],
        ),
      ),
    );
  }
}
