import 'package:material_ui/material_ui.dart';

import 'wm_tokens.dart';

/// The type scale from the brief: Poppins in six styles.
///
/// | Style   | Size/line | Weight   | Used for                          |
/// |---------|-----------|----------|-----------------------------------|
/// | display | 32/40     | SemiBold | Amounts and balances              |
/// | title   | 22/28     | SemiBold | Screen titles, liveness prompts   |
/// | heading | 17/24     | Medium   | Section headings, app bar         |
/// | body    | 15/22     | Regular  | Default text                      |
/// | caption | 13/18     | Regular  | Hints, labels, metadata           |
/// | button  | 15/20     | SemiBold | Buttons                           |
///
/// The styles carry no colour. Text takes [WmTokens.text] from the theme, and
/// a widget that needs another colour adds it with `copyWith(color: ...)`, so
/// one style works on any background.
///
/// Three settings on every style, each on purpose:
///
/// - `height` is the line height divided by the size (40 / 32), because
///   Flutter's height is a multiple of the font size, not points.
/// - `leadingDistribution: even` splits that height equally above and below
///   the glyphs. Poppins's own metrics are tall and top-heavy (1,050 units up,
///   350 down), and the default would push text low inside a 52 dp button.
/// - `letterSpacing: 0`, because [ThemeData] merges these styles over
///   Material's, which carry tracking such as 0.25 and 0.5. Anything left
///   out would leak through.
///
/// Display sets no tabular figures. The brief asks for them on amounts, but
/// Poppins has no `tnum` feature, so `FontFeature.tabularFigures()` would do
/// nothing: amounts use Poppins's own digits.
abstract final class WmType {
  /// The family name the app declares in its pubspec.yaml, which bundles
  /// the font files. The two must match exactly.
  static const String fontFamily = 'Poppins';

  /// 32/40, SemiBold. Amounts and balances.
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 22/28, SemiBold. Screen titles and liveness prompts such as "Turn your
  /// head to the left".
  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 17/24, Medium. Section headings and app bar titles.
  static const TextStyle heading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 15/22, Regular. The default for every Text widget.
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 13/18, Regular. Hints, field labels and metadata such as dates.
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 15/20, SemiBold. Button labels.
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Maps the six styles onto Material's fifteen [TextTheme] slots, so stock
  /// widgets pick up the brief's type. The comments name the widgets that
  /// read each slot.
  static TextTheme textTheme(WmTokens t) {
    final TextStyle displayText = display.copyWith(color: t.text);
    final TextStyle titleText = title.copyWith(color: t.text);
    final TextStyle bodyText = body.copyWith(color: t.text);
    return TextTheme(
      // One display size and one title size in the brief.
      displayLarge: displayText,
      displayMedium: displayText,
      displaySmall: displayText,
      headlineLarge: titleText,
      headlineMedium: titleText,
      headlineSmall: titleText,
      titleLarge: titleText,
      titleMedium: heading.copyWith(color: t.text), // list headers, tabs
      titleSmall: bodyText.copyWith(fontWeight: FontWeight.w500),
      bodyLarge: bodyText, // what you type into a text field
      bodyMedium: bodyText, // the default for every Text widget
      bodySmall: caption.copyWith(color: t.textSecondary), // helper text
      labelLarge: button.copyWith(color: t.text), // buttons, menus
      labelMedium: caption.copyWith(
        color: t.text,
        fontWeight: FontWeight.w500,
      ), // chips, tab labels
      labelSmall: caption.copyWith(color: t.textSecondary),
    );
  }
}
