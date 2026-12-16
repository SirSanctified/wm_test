import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';
import 'wm_panel.dart';

/// A small capitalised heading over a group of rows: "APPEARANCE".
class WmSection extends StatelessWidget {
  const WmSection({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: WmSize.xxs, bottom: WmSize.xs),
          // Read as written ("Appearance"), not letter by letter.
          child: Semantics(
            header: true,
            label: title,
            excludeSemantics: true,
            child: Text(
              title.toUpperCase(),
              style: WmType.caption.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: t.text,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Rows in a panel with hairlines between them: settings, card controls.
class WmRowGroup extends StatelessWidget {
  const WmRowGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    return WmPanel(
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: t.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A setting that's on or off: the label, an optional line under it, and
/// an adaptive switch (iOS style on Apple devices).
class WmSwitchRow extends StatelessWidget {
  const WmSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String label;
  final bool value;

  /// Null disables the switch, for example while a change is saving.
  final ValueChanged<bool>? onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: _RowFrame(
        label: label,
        subtitle: subtitle,
        enabled: onChanged != null,
        trailing: Switch.adaptive(value: value, onChanged: onChanged),
      ),
    );
  }
}

/// A row that opens something (Change PIN, Licences) or just shows a value
/// (Running on). With [onTap] null it isn't tappable and has no chevron.
class WmLinkRow extends StatelessWidget {
  const WmLinkRow({
    required this.label,
    this.value,
    this.trailing,
    this.subtitle,
    this.onTap,
    super.key,
  });

  final String label;

  /// On the right, muted: "After 1 minute", "wm_ui".
  final String? value;

  /// On the right, after [value]: a status pill, for example.
  final Widget? trailing;

  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final onTap = this.onTap;
    final row = _RowFrame(
      label: label,
      subtitle: subtitle,
      enabled: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value case final value?)
            ConstrainedBox(
              // Long values wrap rather than squeeze the label away.
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: WmType.body.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: t.text,
                ),
              ),
            ),
          ?trailing,
          if (onTap != null) ...[
            const SizedBox(width: WmSize.xxs),
            Icon(Icons.chevron_right_rounded, size: 20, color: t.text),
          ],
        ],
      ),
    );

    return MergeSemantics(
      child: onTap == null
          ? row
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: row),
            ),
    );
  }
}

/// The shared layout: label (and subtitle) on the left, something on the
/// right, at least 52 tall.
class _RowFrame extends StatelessWidget {
  const _RowFrame({
    required this.label,
    required this.subtitle,
    required this.enabled,
    required this.trailing,
  });

  final String label;
  final String? subtitle;
  final bool enabled;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: WmSize.xs),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: WmType.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: enabled ? t.text : t.disabledText,
                    ),
                  ),
                  if (subtitle case final subtitle?) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: WmType.caption.copyWith(color: t.text),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: WmSize.sm),
            trailing,
          ],
        ),
      ),
    );
  }
}
