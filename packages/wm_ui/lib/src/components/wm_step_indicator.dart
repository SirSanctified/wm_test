import 'package:material_ui/material_ui.dart';

import '../theme/wm_tokens.dart';
import '../theme/wm_metrics.dart';

enum WmIndicatorType { bar, dot }

enum WmIndicatorSize {
  small(bar: 2, dot: 8, currentDot: 24),
  medium(bar: 4, dot: 12, currentDot: 28),
  large(bar: 8, dot: 16, currentDot: 36);

  const WmIndicatorSize({
    required this.bar,
    required this.dot,
    required this.currentDot,
  });
  final double bar;
  final double dot;
  final double currentDot;
}

class WmStepIndicator extends StatelessWidget {
  const WmStepIndicator({
    required this.total,
    required this.current,
    this.type = WmIndicatorType.bar,
    this.size = WmIndicatorSize.medium,
    super.key,
  }) : assert(total > 0, 'Total steps must be greater than 0'),
       assert(current > 0, 'Current step must be greater than 0'),
       assert(
         current <= total,
         'Current step must be less than or equal to total steps',
       );

  final int total;
  final int current;
  final WmIndicatorType type;
  final WmIndicatorSize size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $current of $total',
      excludeSemantics: true,
      child: type == WmIndicatorType.bar
          ? _buildBarIndicator(context)
          : _buildDotIndicator(context),
    );
  }

  Color _colorFor(int index, WmTokens t) {
    final step = index + 1;
    if (step < current) return t.primary; // done
    if (step == current) return t.warning; // current
    return t.line; // upcoming
  }

  Row _buildDotIndicator(BuildContext context) {
    return Row(
      spacing: WmSize.md,
      children: List.generate(
        total,
        (index) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(
              Radius.circular(WmRadius.pill),
            ),
            color: _colorFor(index, WmTokens.of(context)),
          ),
          // apply sizes, with the current step being longer than the others
          child: SizedBox(
            width: index + 1 == current ? size.currentDot : size.dot,
            height: size.dot,
          ),
        ),
      ),
    );
  }

  Row _buildBarIndicator(BuildContext context) {
    return Row(
      spacing: WmSize.xxs,
      children: List.generate(
        total,
        (index) => Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _colorFor(index, WmTokens.of(context)),
              borderRadius: BorderRadius.all(Radius.circular(size.bar / 2)),
            ),
            child: SizedBox(height: size.bar),
          ),
        ),
      ),
    );
  }
}
