import 'package:material_ui/material_ui.dart';

/// The tone of a status, so a component can colour it without knowing what it
/// means. The app maps its own types onto these, as the brief does:
///
/// | Status         | Tone      |
/// |----------------|-----------|
/// | Pending        | [warning] |
/// | Paid, Active   | [success] |
/// | Failed         | [error]   |
/// | Cancelled      | [neutral] |
///
/// Colour is never the only signal: a status chip always shows its word too
/// (WCAG 1.4.1).
enum WmTone {
  /// Text secondary on a muted surface: "Cancelled". Over, but nothing went
  /// wrong, so it gets no colour.
  neutral,

  /// Green: "Paid", "Active".
  success,

  /// Amber: "Pending". Still moving, or waiting on someone.
  warning,

  /// Red: "Failed".
  error,
}

/// The colours one [WmTone] needs. [fill] is a solid shape such as a status
/// dot or a result badge, with [onFill] on top. [tint] is a soft background
/// such as a chip, with [onTint] text. Every pair passes 4.5:1 in both themes.
typedef WmToneColors = ({Color fill, Color onFill, Color tint, Color onTint});

/// Every colour the app uses, by role, for one brightness.
///
/// The theme has three layers, each with one job:
///
/// 1. [WmTokens] (this file) holds the palette. Hex codes live here and
///    nowhere else.
/// 2. `WmTheme` translates the tokens into a Material [ColorScheme] and
///    component themes, so stock widgets (dialogs, text fields, snack bars)
///    match without per-screen styling.
/// 3. Components call [WmTokens.of] and never use a raw [Color].
///
/// The palette starts from Wiremit's three brand colours: Malachite green
/// (#17CF17), Daintree (#022731) and Jagged Ice (#C5EAD6). DECISIONS.md, at
/// the repository root, says where each one goes and why.
///
/// It is a [ThemeExtension], so it travels inside [ThemeData], and when the
/// theme mode changes, Flutter animates every token from light to dark
/// through [lerp].
class WmTokens extends ThemeExtension<WmTokens> {
  /// Creates a token set. The app uses [light] and [dark]; tests and the
  /// gallery can build others with [copyWith].
  const WmTokens({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.line,
    required this.outline,
    required this.text,
    required this.textSecondary,
    required this.onText,
    required this.primary,
    required this.primaryPressed,
    required this.onPrimary,
    required this.primaryTint,
    required this.onPrimaryTint,
    required this.primaryText,
    required this.brand,
    required this.onBrand,
    required this.onBrandMuted,
    required this.success,
    required this.onSuccess,
    required this.successTint,
    required this.successText,
    required this.warning,
    required this.onWarning,
    required this.warningTint,
    required this.warningText,
    required this.error,
    required this.onError,
    required this.errorTint,
    required this.errorText,
    required this.disabledFill,
    required this.disabledText,
    required this.skeleton,
    required this.switchOff,
  });

  /// The light theme.
  static const light = WmTokens(
    // Surfaces and edges
    background: Color(0xFFF3F6F7),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE8EEF0),
    line: Color(0xFFD7E0E3),
    outline: Color(0xFF6A7E85),
    // Text
    text: Color(0xFF022731),
    textSecondary: Color(0xFF4A5E65),
    onText: Color(0xFFFFFFFF),
    // Brand green
    primary: Color(0xFF17CF17),
    primaryPressed: Color(0xFF12B312),
    onPrimary: Color(0xFF022731),
    primaryTint: Color(0xFFC5EAD6),
    onPrimaryTint: Color(0xFF022731),
    primaryText: Color(0xFF0A6B25),
    // Brand surface
    brand: Color(0xFF022731),
    onBrand: Color(0xFFFFFFFF),
    onBrandMuted: Color(0xFFA7C4C9),
    // Status
    success: Color(0xFF12803A),
    onSuccess: Color(0xFFFFFFFF),
    successTint: Color(0xFFDCF2E3),
    successText: Color(0xFF0D672E),
    warning: Color(0xFFF2A100),
    onWarning: Color(0xFF022731),
    warningTint: Color(0xFFFFF0CF),
    warningText: Color(0xFF8A4B00),
    error: Color(0xFFD0281F),
    onError: Color(0xFFFFFFFF),
    errorTint: Color(0xFFFCE7E5),
    errorText: Color(0xFFAD2018),
    // States
    disabledFill: Color(0xFFE3E9EB),
    disabledText: Color(0xFF7E9096),
    skeleton: Color(0xFFE1E8EA),
    switchOff: Color(0xFFC0CDD1),
  );

  /// The dark theme, built on Daintree: the surface is Daintree itself.
  ///
  /// Dark surfaces are close in lightness, so the shapes around the text are
  /// tuned to stay visible, not just the text: cards stand 1.22:1 off the
  /// page, their edges 2:1, the brand card 1.96:1, tinted circles 1.67:1.
  /// WCAG asks none of those, but at less the screen reads as one flat sheet.
  static const dark = WmTokens(
    // Surfaces and edges
    background: Color(0xFF011116),
    surface: Color(0xFF022731),
    surfaceMuted: Color(0xFF0C414F),
    line: Color(0xFF1C5968),
    outline: Color(0xFF69909A),
    // Text
    text: Color(0xFFEAF3F4),
    textSecondary: Color(0xFFA6BEC3),
    onText: Color(0xFF022731),
    // Brand green
    primary: Color(0xFF17CF17),
    primaryPressed: Color(0xFF45DC45),
    onPrimary: Color(0xFF022731),
    primaryTint: Color(0xFF0F503C),
    onPrimaryTint: Color(0xFFC5EAD6),
    primaryText: Color(0xFF45DC45),
    // Brand surface
    brand: Color(0xFF0A4A5A),
    onBrand: Color(0xFFFFFFFF),
    onBrandMuted: Color(0xFFA7C4C9),
    // Status
    success: Color(0xFF3DD46A),
    onSuccess: Color(0xFF022731),
    successTint: Color(0xFF0E3D2A),
    successText: Color(0xFF6FE391),
    warning: Color(0xFFF5B33D),
    onWarning: Color(0xFF022731),
    warningTint: Color(0xFF3F2D08),
    warningText: Color(0xFFFFC966),
    error: Color(0xFFFF6F61),
    onError: Color(0xFF022731),
    errorTint: Color(0xFF47150F),
    errorText: Color(0xFFFF9D93),
    // States
    disabledFill: Color(0xFF14404E),
    disabledText: Color(0xFF5F7D84),
    skeleton: Color(0xFF0F3A45),
    switchOff: Color(0xFF2C5661),
  );

  /// The tokens of the nearest [Theme].
  ///
  /// Throws in debug builds if the theme wasn't built by `WmTheme`, which
  /// catches a missing theme in widget tests straight away.
  static WmTokens of(BuildContext context) {
    final WmTokens? tokens = Theme.of(context).extension<WmTokens>();
    assert(
      tokens != null,
      'No WmTokens in this Theme. Build ThemeData with WmTheme.light() or WmTheme.dark().',
    );
    return tokens!;
  }

  // Surfaces and edges

  /// The screen behind everything. Material calls this role `surface`.
  final Color background;

  /// Cards, sheets, dialogs, the tab bar and text fields.
  final Color surface;

  /// Sunken areas: keypad keys, the Cancelled chip, filled rows.
  final Color surfaceMuted;

  /// Dividers and card edges. Decoration only: too faint to mark where a
  /// control is.
  final Color line;

  /// The edge of a control that has nothing else to show where it is, such
  /// as an empty text field. At least 3:1 on background, surface and
  /// surfaceMuted (WCAG 1.4.11).
  final Color outline;

  // Text

  /// Body text and icons. Daintree (#022731) in light mode: Wiremit's own
  /// dark colour is the ink.
  final Color text;

  /// Hints, labels, metadata and the Cancelled status. Still 4.5:1 on every
  /// surface it sits on.
  final Color textSecondary;

  /// Text on a [text]-coloured fill: snack bars and the neutral badge.
  final Color onText;

  // Brand green

  /// Malachite (#17CF17), Wiremit's green, in both themes. A fill only: the
  /// primary button, the on switch, the amount accent on the brand card.
  /// Never text on a light surface, where it is 2.1:1. For green text use
  /// [primaryText].
  final Color primary;

  /// The [primary] fill while it is pressed: darker in light mode, lighter
  /// in dark mode.
  final Color primaryPressed;

  /// Text and icons on [primary]: Daintree in both themes (7.46:1). White
  /// would be 2.1:1.
  final Color onPrimary;

  /// Jagged Ice (#C5EAD6) in light mode: selected backgrounds such as the
  /// tab indicator, a chosen chip and the progress track.
  final Color primaryTint;

  /// Text and icons on [primaryTint].
  final Color onPrimaryTint;

  /// The green that reads on surfaces: links, text buttons, focus rings,
  /// selected text. Same hue as [primary], darkened in light mode until it
  /// passes 4.5:1 on Jagged Ice as well as on white.
  final Color primaryText;

  // Brand surface

  /// The brand card behind the balance: Daintree in light mode, one step
  /// lighter than the surface in dark mode so it still stands out.
  final Color brand;

  /// Text on [brand]: white in both themes.
  final Color onBrand;

  /// Secondary text on [brand], such as "Available balance".
  final Color onBrandMuted;

  // Status

  /// Success fills and icons: "Paid", "Active". A deeper green than
  /// [primary] so a status never looks like a button.
  final Color success;

  /// Text and icons on [success].
  final Color onSuccess;

  /// Background of success chips.
  final Color successTint;

  /// Success text, on [successTint] or on any surface.
  final Color successText;

  /// Amber fills: "Pending". Too light for icons or text on a light
  /// surface; use [warningText] for those.
  final Color warning;

  /// Text and icons on [warning]: Daintree.
  final Color onWarning;

  /// Background of warning chips.
  final Color warningTint;

  /// Warning text and icons, on [warningTint] or on any surface.
  final Color warningText;

  /// Error borders, error icons and failure fills: "Failed".
  final Color error;

  /// Text and icons on [error].
  final Color onError;

  /// Background of error chips and fields in error.
  final Color errorTint;

  /// Error text, on [errorTint] or on any surface.
  final Color errorText;

  // States

  /// Disabled controls. WCAG exempts inactive controls from contrast
  /// minimums, so these stay quiet on purpose.
  final Color disabledFill;

  /// Text and icons on disabled controls.
  final Color disabledText;

  /// Loading placeholder bars.
  final Color skeleton;

  /// The track of a switch that is off.
  final Color switchOff;

  // Derived token: a getter, not a field, because it always equals another
  // token.

  /// Text and marks on a [primaryText] fill, which is what Material paints
  /// its checkbox, radio and selected date with. White in light mode and
  /// Daintree in dark mode: both are the [surface] colour.
  Color get onPrimaryText => surface;

  /// The colours for one status tone, for example
  /// `WmTokens.of(context).tone(WmTone.warning)` for a Pending chip.
  WmToneColors tone(WmTone which) => switch (which) {
    WmTone.neutral => (
      fill: textSecondary,
      onFill: onText,
      tint: surfaceMuted,
      onTint: textSecondary,
    ),
    WmTone.success => (
      fill: success,
      onFill: onSuccess,
      tint: successTint,
      onTint: successText,
    ),
    WmTone.warning => (
      fill: warning,
      onFill: onWarning,
      tint: warningTint,
      onTint: warningText,
    ),
    WmTone.error => (
      fill: error,
      onFill: onError,
      tint: errorTint,
      onTint: errorText,
    ),
  };

  @override
  WmTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? line,
    Color? outline,
    Color? text,
    Color? textSecondary,
    Color? onText,
    Color? primary,
    Color? primaryPressed,
    Color? onPrimary,
    Color? primaryTint,
    Color? onPrimaryTint,
    Color? primaryText,
    Color? brand,
    Color? onBrand,
    Color? onBrandMuted,
    Color? success,
    Color? onSuccess,
    Color? successTint,
    Color? successText,
    Color? warning,
    Color? onWarning,
    Color? warningTint,
    Color? warningText,
    Color? error,
    Color? onError,
    Color? errorTint,
    Color? errorText,
    Color? disabledFill,
    Color? disabledText,
    Color? skeleton,
    Color? switchOff,
  }) {
    return WmTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      line: line ?? this.line,
      outline: outline ?? this.outline,
      text: text ?? this.text,
      textSecondary: textSecondary ?? this.textSecondary,
      onText: onText ?? this.onText,
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryTint: primaryTint ?? this.primaryTint,
      onPrimaryTint: onPrimaryTint ?? this.onPrimaryTint,
      primaryText: primaryText ?? this.primaryText,
      brand: brand ?? this.brand,
      onBrand: onBrand ?? this.onBrand,
      onBrandMuted: onBrandMuted ?? this.onBrandMuted,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successTint: successTint ?? this.successTint,
      successText: successText ?? this.successText,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningTint: warningTint ?? this.warningTint,
      warningText: warningText ?? this.warningText,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorTint: errorTint ?? this.errorTint,
      errorText: errorText ?? this.errorText,
      disabledFill: disabledFill ?? this.disabledFill,
      disabledText: disabledText ?? this.disabledText,
      skeleton: skeleton ?? this.skeleton,
      switchOff: switchOff ?? this.switchOff,
    );
  }

  /// Blends two token sets. [ThemeData.lerp] calls this while the theme
  /// animates, so a mode change fades instead of snapping.
  @override
  WmTokens lerp(WmTokens? other, double t) {
    if (other is! WmTokens) {
      return this;
    }
    return WmTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      line: Color.lerp(line, other.line, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      onText: Color.lerp(onText, other.onText, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryPressed: Color.lerp(primaryPressed, other.primaryPressed, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryTint: Color.lerp(primaryTint, other.primaryTint, t)!,
      onPrimaryTint: Color.lerp(onPrimaryTint, other.onPrimaryTint, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      onBrandMuted: Color.lerp(onBrandMuted, other.onBrandMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successTint: Color.lerp(successTint, other.successTint, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningTint: Color.lerp(warningTint, other.warningTint, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      errorTint: Color.lerp(errorTint, other.errorTint, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
      disabledFill: Color.lerp(disabledFill, other.disabledFill, t)!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      switchOff: Color.lerp(switchOff, other.switchOff, t)!,
    );
  }
}
