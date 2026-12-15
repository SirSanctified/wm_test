import 'package:flutter/widgets.dart';

/// Every length in the design system: the brief's 4-point spacing steps,
/// the screen padding, and the fixed sizes of touch targets, buttons, icons
/// and borders. Screens use these instead of raw numbers:
///
/// ```dart
/// const SizedBox(height: WmSize.lg)
/// const EdgeInsets.symmetric(horizontal: WmSize.screen)
/// ```
abstract final class WmSize {
  // Spacing: the 4-point grid (4, 8, 12, 16, 24, 32).

  /// 4. Between an icon and its label.
  static const double xxs = 4;

  /// 8. Between a field's label and the field, and lines that belong
  /// together.
  static const double xs = 8;

  /// 12. Between rows in a group.
  static const double sm = 12;

  /// 16. Inside cards and between groups.
  static const double md = 16;

  /// 24. Between sections, and the side padding inside buttons.
  static const double lg = 24;

  /// 32. Above a screen's main action.
  static const double xl = 32;

  /// 20. The left and right edges of every screen. The one value off the
  /// 4-point steps, set by the brief.
  static const double screen = 20;

  // Fixed sizes

  /// 48. The smallest touch target, in both directions.
  static const double touchTarget = 48;

  /// 52. The height of primary and secondary buttons at 100% text. It is a
  /// minimum, so buttons grow with larger text instead of clipping.
  static const double button = 52;

  /// 24. Icons.
  static const double icon = 24;

  /// 1.5. The stroke of an outlined icon at 24 px, for icons drawn in code
  /// or exported as SVG.
  static const double iconStroke = 1.5;

  /// 1.5. Field edges and the secondary button's outline: the same weight
  /// as the icon stroke, so lines and icons match.
  static const double border = 1.5;

  /// 2. Focused edges and focus rings. Thicker than [border], so focus
  /// doesn't rely on colour alone.
  static const double borderFocused = 2;
}

/// Corner radii, named by what they are for, as the brief names them.
abstract final class WmRadius {
  /// 8. Text fields and code boxes.
  static const double input = 8;

  /// 12. Cards, dialogs, snack bars and the tops of bottom sheets. The brief
  /// gives no separate radius for sheets and dialogs, so they count as cards.
  static const double card = 12;

  /// Fully round ends: buttons and chips. Any value at least half the
  /// height gives a pill; 999 covers every size.
  static const double pill = 999;
}

/// The brief's motion: 200 ms, ease-out, and none at all when the person has
/// asked their phone to reduce motion.
abstract final class WmMotion {
  /// 200 ms, for every transition.
  static const Duration duration = Duration(milliseconds: 200);

  /// Ease-out: starts fast and settles, so a response feels immediate.
  /// [Curves.easeOut] is the CSS ease-out curve.
  static const Curve curve = Curves.easeOut;

  /// [duration], or zero when Remove Animations (Android) or Reduce Motion
  /// (iOS) is on. Use this, not [duration], in widgets:
  ///
  /// ```dart
  /// AnimatedOpacity(duration: WmMotion.of(context), curve: WmMotion.curve, ...)
  /// ```
  static Duration of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
