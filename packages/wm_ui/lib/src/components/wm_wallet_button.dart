import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';

/// The four looks of [WmWalletButton], as in the component gallery.
enum WmWalletButtonState {
  /// "Add to phone wallet". Disabled when onPressed is null.
  ready,

  /// "Adding to wallet…", with a spinner. Ignores taps.
  adding,

  /// "In your phone wallet", in green. Ignores taps.
  added,

  /// "Phone wallet not available". Ignores taps.
  unavailable,
}

/// The Add to phone wallet button.
///
/// It copies neither Apple's nor Google's button on purpose: their
/// guidelines reserve those for real wallet support, and this app only
/// simulates it. A real release would use PKAddPassButton and Google's
/// official button instead.
class WmWalletButton extends StatelessWidget {
  const WmWalletButton({
    required this.onPressed,
    this.state = WmWalletButtonState.ready,
    super.key,
  });

  /// Called on tap in the ready state. Null disables the button.
  final VoidCallback? onPressed;
  final WmWalletButtonState state;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final enabled = state == WmWalletButtonState.ready && onPressed != null;

    final (Color fill, Color ink, String label) = switch (state) {
      WmWalletButtonState.ready when enabled => (
        t.text,
        t.onText,
        'Add to phone wallet',
      ),
      WmWalletButtonState.ready => (
        t.disabledFill,
        t.disabledText,
        'Add to phone wallet',
      ),
      WmWalletButtonState.adding => (t.text, t.onText, 'Adding to wallet…'),
      WmWalletButtonState.added => (
        t.successTint,
        t.successText,
        'In your phone wallet',
      ),
      WmWalletButtonState.unavailable => (
        t.disabledFill,
        t.disabledText,
        'Phone wallet not available',
      ),
    };

    final Widget? icon = switch (state) {
      WmWalletButtonState.ready => Icon(
        Icons.account_balance_wallet_outlined,
        size: 20,
        color: ink,
      ),
      WmWalletButtonState.adding => SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: ink),
      ),
      WmWalletButtonState.added => Icon(
        Icons.check_rounded,
        size: 20,
        color: ink,
      ),
      WmWalletButtonState.unavailable => null,
    };

    return Semantics(
      button: true,
      enabled: enabled,
      // Announced when the state changes: adding, then added.
      liveRegion: state != WmWalletButtonState.ready,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(WmRadius.input),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            // Grows with large text instead of clipping it.
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WmSize.md,
                vertical: WmSize.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[icon, const SizedBox(width: 10)],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: WmType.button.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
