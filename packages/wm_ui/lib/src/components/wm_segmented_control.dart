import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';

/// One choice in [WmSegmentedControl].
class WmSegment<T> {
  const WmSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Two to four choices side by side, one selected: the theme in Profile,
/// the document type in KYC.
class WmSegmentedControl<T> extends StatelessWidget {
  const WmSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final List<WmSegment<T>> segments;
  final T selected;

  /// Null disables every segment, for example while a photo saves.
  final ValueChanged<T>? onChanged;

  /// What the group is, for screen readers: "Theme", "Document".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final onChanged = this.onChanged;
    return Semantics(
      container: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.successTint,
          borderRadius: BorderRadius.circular(WmRadius.input),
        ),
        child: Padding(
          padding: const EdgeInsets.all(WmSize.xxs),
          child: Row(
            spacing: WmSize.xxs,
            children: [
              for (final segment in segments)
                Expanded(
                  child: _Segment(
                    segment: segment,
                    selected: segment.value == selected,
                    onTap: onChanged == null
                        ? null
                        : () => onChanged(segment.value),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.segment,
    required this.selected,
    required this.onTap,
  });

  final WmSegment<T> segment;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final enabled = onTap != null;
    final Color fill;
    final Color ink;
    if (selected) {
      fill = enabled ? t.primary : t.disabledText;
      ink = enabled ? t.onPrimary : t.surface;
    } else {
      fill = Colors.transparent;
      ink = enabled ? t.text : t.disabledText;
    }

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(11),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // A tap on the chosen one changes nothing, so it isn't sent.
          onTap: selected ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WmSize.xxs,
                vertical: WmSize.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (segment.icon case final icon?) ...[
                    Icon(icon, size: 16, color: ink),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      segment.label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: WmType.body.copyWith(
                        fontSize: 13.5,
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
