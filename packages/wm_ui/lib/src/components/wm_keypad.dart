import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';

/// A number pad for PINs: 1 to 9, then a gap, 0 and delete.
///
/// On-screen keys instead of the phone keyboard: the layout is the same on
/// every phone, nothing is suggested or remembered by the keyboard, and
/// third-party keyboards never see the PIN.
class WmKeypad extends StatelessWidget {
  const WmKeypad({
    required this.onDigit,
    required this.onDelete,
    this.enabled = true,
    this.onBiometric,
    this.biometricLabel = 'Unlock with biometrics',
    this.biometricIcon = Icons.fingerprint,
    super.key,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onDelete;

  /// False while the PIN is being saved or checked.
  final bool enabled;

  /// Shows the biometric key in the bottom-left gap. Null leaves the gap.
  final VoidCallback? onBiometric;

  /// What screen readers say for that key: "Unlock with Face ID".
  final String biometricLabel;
  final IconData biometricIcon;

  static const List<List<int>> _rows = <List<int>>[
    <int>[1, 2, 3],
    <int>[4, 5, 6],
    <int>[7, 8, 9],
  ];

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final ink = enabled ? t.text : t.disabledText;
    final digitStyle = WmType.body.copyWith(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: ink,
    );

    Widget digitKey(int digit) => _Key(
      label: '$digit',
      filled: true,
      onPressed: enabled ? () => onDigit(digit) : null,
      child: Text('$digit', style: digitStyle),
    );

    // Big keys with single characters: extra text size adds nothing, and
    // the pad must still fit on screen.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        spacing: WmSize.xs,
        children: [
          for (final row in _rows)
            _KeyRow(children: [for (final digit in row) digitKey(digit)]),
          _KeyRow(
            children: [
              if (onBiometric case final onBiometric?)
                _Key(
                  label: biometricLabel,
                  filled: false,
                  onPressed: enabled ? onBiometric : null,
                  child: Icon(
                    biometricIcon,
                    size: 30,
                    color: enabled ? t.primary : t.disabledText,
                  ),
                )
              else
                const SizedBox.shrink(),
              digitKey(0),
              _Key(
                label: 'Delete',
                filled: false,
                onPressed: enabled ? onDelete : null,
                child: Icon(Icons.backspace_outlined, size: 26, color: ink),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeyRow extends StatelessWidget {
  const _KeyRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: WmSize.xs,
      children: [for (final key in children) Expanded(child: key)],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.label,
    required this.filled,
    required this.onPressed,
    required this.child,
  });

  final String label;
  final bool filled;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    // A local copy, because Dart can't promote a public field to non-null.
    final press = onPressed;

    return Semantics(
      button: true,
      enabled: press != null,
      label: label,
      onTap: press,
      excludeSemantics: true,
      child: Material(
        color: filled ? t.surfaceMuted : Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WmRadius.input)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: press == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  press();
                },
          child: ConstrainedBox(
            // A minimum, so the key grows rather than clips.
            constraints: const BoxConstraints(minHeight: 64),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
