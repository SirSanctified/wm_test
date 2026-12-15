import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

/// Text pairs: foreground, background and where the pair appears. WCAG 2.2
/// 1.4.3 asks for 4.5:1.
List<(String, Color, Color)> _textPairs(WmTokens t) => <(String, Color, Color)>[
  ('text on background', t.text, t.background),
  ('text on surface', t.text, t.surface),
  ('text on muted surface', t.text, t.surfaceMuted),
  ('text on Jagged Ice', t.text, t.primaryTint),
  ('secondary text on background', t.textSecondary, t.background),
  ('secondary text on surface', t.textSecondary, t.surface),
  ('Cancelled chip', t.textSecondary, t.surfaceMuted),
  ('secondary text on Jagged Ice', t.textSecondary, t.primaryTint),
  ('links and text buttons on background', t.primaryText, t.background),
  ('links and text buttons on surface', t.primaryText, t.surface),
  ('text-green on muted surface', t.primaryText, t.surfaceMuted),
  ('text-green on Jagged Ice', t.primaryText, t.primaryTint),
  (
    "Material's checkbox tick and selected date",
    t.onPrimaryText,
    t.primaryText,
  ),
  ('primary button label', t.onPrimary, t.primary),
  ('primary button label, pressed', t.onPrimary, t.primaryPressed),
  ('selected tab and chip', t.onPrimaryTint, t.primaryTint),
  ('brand card text', t.onBrand, t.brand),
  ('brand card secondary text', t.onBrandMuted, t.brand),
  ('green figures on the brand card', t.primary, t.brand),
  ('snack bar text', t.onText, t.text),
  ('neutral badge', t.onText, t.textSecondary),
  ('success badge', t.onSuccess, t.success),
  ('Paid chip', t.successText, t.successTint),
  ('success text on background', t.successText, t.background),
  ('success text on surface', t.successText, t.surface),
  ('warning badge', t.onWarning, t.warning),
  ('Pending chip', t.warningText, t.warningTint),
  ('warning text on background', t.warningText, t.background),
  ('warning text on surface', t.warningText, t.surface),
  ('error badge', t.onError, t.error),
  ('Failed chip', t.errorText, t.errorTint),
  ('error text on background', t.errorText, t.background),
  ('error text on surface', t.errorText, t.surface),
  ("Material's fallback error text on background", t.error, t.background),
  ("Material's fallback error text on surface", t.error, t.surface),
];

/// Parts of controls you must see to use them. WCAG 2.2 1.4.11 asks for 3:1.
List<(String, Color, Color)> _controlPairs(WmTokens t) =>
    <(String, Color, Color)>[
      ('text field edge on background', t.outline, t.background),
      ('text field edge on surface', t.outline, t.surface),
      ('text field edge on muted surface', t.outline, t.surfaceMuted),
      ('focused field edge on background', t.primaryText, t.background),
      ('focused field edge on surface', t.primaryText, t.surface),
      ('error edge on background', t.error, t.background),
      ('error edge on surface', t.error, t.surface),
      ('success icon on background', t.success, t.background),
      ('success icon on surface', t.success, t.surface),
      ('warning icon on background', t.warningText, t.background),
      ('warning icon on surface', t.warningText, t.surface),
      ('off switch thumb on its track', t.textSecondary, t.switchOff),
      ('on switch thumb on its track', t.onPrimary, t.primary),
      ('selected tab icon on its indicator', t.onPrimaryTint, t.primaryTint),
    ];

// Not checked, on purpose:
// - primary (the brand green) against the page: 1.94:1 light. The primary
//   button's label identifies it, so WCAG 1.4.11 doesn't ask for its fill to
//   stand out from the page. The label pair above is what counts, and focus
//   adds a Daintree ring.
// - warning as an icon on a light surface: amber is a fill only.
// - line: decoration only, never the edge you need to find a control.
// - disabled colours: WCAG exempts inactive controls.
// - skeleton: placeholders that carry no information.

void main() {
  for (final (String mode, WmTokens tokens) in <(String, WmTokens)>[
    ('light', WmTokens.light),
    ('dark', WmTokens.dark),
  ]) {
    group('$mode contrast', () {
      for (final (String pair, Color fg, Color bg) in _textPairs(tokens)) {
        test('$pair is at least 4.5:1', () {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5));
        });
      }
      for (final (String pair, Color fg, Color bg) in _controlPairs(tokens)) {
        test('$pair is at least 3:1', () {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(3.0));
        });
      }
    });
  }

  test("the snack bar's action reads on the snack bar in both themes", () {
    // The bar is the ink colour, so its action takes the other theme's
    // text-green.
    expect(
      contrastRatio(WmTokens.dark.primaryText, WmTokens.light.text),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(WmTokens.light.primaryText, WmTokens.dark.text),
      greaterThanOrEqualTo(4.5),
    );
  });

  group('contrastRatio', () {
    test('matches the WCAG extremes', () {
      expect(
        contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
        closeTo(21, 0.01),
      );
      expect(
        contrastRatio(const Color(0xFF777777), const Color(0xFF777777)),
        1,
      );
    });

    test('ignores argument order', () {
      expect(
        contrastRatio(WmTokens.light.text, WmTokens.light.background),
        contrastRatio(WmTokens.light.background, WmTokens.light.text),
      );
    });
  });

  group('WmTokens', () {
    test("keeps Wiremit's three brand colours exact", () {
      expect(WmTokens.light.primary, const Color(0xFF17CF17));
      expect(WmTokens.dark.primary, const Color(0xFF17CF17));
      expect(WmTokens.light.text, const Color(0xFF022731));
      expect(WmTokens.light.brand, const Color(0xFF022731));
      expect(WmTokens.dark.surface, const Color(0xFF022731));
      expect(WmTokens.light.primaryTint, const Color(0xFFC5EAD6));
      expect(WmTokens.dark.onPrimaryTint, const Color(0xFFC5EAD6));
    });

    test('lerp starts at one set and ends at the other', () {
      final WmTokens start = WmTokens.light.lerp(WmTokens.dark, 0);
      final WmTokens end = WmTokens.light.lerp(WmTokens.dark, 1);
      expect(start.background, WmTokens.light.background);
      expect(end.background, WmTokens.dark.background);
      expect(end.switchOff, WmTokens.dark.switchOff);
    });

    test('lerp with nothing to blend with keeps its own values', () {
      expect(WmTokens.light.lerp(null, 0.5), same(WmTokens.light));
    });

    test('copyWith changes only what it is given', () {
      const Color red = Color(0xFFFF0000);
      final WmTokens changed = WmTokens.light.copyWith(primary: red);
      expect(changed.primary, red);
      expect(changed.text, WmTokens.light.text);
    });

    test('every tone has readable text on its fill and its tint', () {
      for (final WmTokens tokens in <WmTokens>[WmTokens.light, WmTokens.dark]) {
        for (final WmTone tone in WmTone.values) {
          final WmToneColors colors = tokens.tone(tone);
          expect(
            contrastRatio(colors.onFill, colors.fill),
            greaterThanOrEqualTo(4.5),
            reason: '$tone fill',
          );
          expect(
            contrastRatio(colors.onTint, colors.tint),
            greaterThanOrEqualTo(4.5),
            reason: '$tone tint',
          );
        }
      }
    });

    test('Cancelled is text secondary, as the brief says', () {
      final WmToneColors neutral = WmTokens.light.tone(WmTone.neutral);
      expect(neutral.onTint, WmTokens.light.textSecondary);
    });

    testWidgets('of(context) reads the tokens from the theme', (
      WidgetTester tester,
    ) async {
      late WmTokens found;
      await tester.pumpWidget(
        MaterialApp(
          theme: WmTheme.light(),
          darkTheme: WmTheme.dark(),
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (BuildContext context) {
              found = WmTokens.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(found.background, WmTokens.dark.background);
    });
  });

  group('WmTheme', () {
    test('the ColorScheme comes from the tokens', () {
      final ThemeData theme = WmTheme.dark();
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.colorScheme.surface, WmTokens.dark.background);
      expect(theme.colorScheme.surfaceContainerLow, WmTokens.dark.surface);
      expect(theme.scaffoldBackgroundColor, WmTokens.dark.background);
      expect(theme.extension<WmTokens>(), same(WmTokens.dark));
    });

    test("Material's primary is the text-green; the brand green is the "
        'container', () {
      final ColorScheme scheme = WmTheme.light().colorScheme;
      expect(scheme.primary, WmTokens.light.primaryText);
      expect(scheme.primaryContainer, WmTokens.light.primary);
      expect(scheme.onPrimaryContainer, WmTokens.light.onPrimary);
      expect(scheme.secondaryContainer, WmTokens.light.primaryTint);
    });

    test('the primary button is the brand green with a Daintree label', () {
      final ButtonStyle style = WmTheme.light().filledButtonTheme.style!;
      expect(
        style.backgroundColor!.resolve(<WidgetState>{}),
        const Color(0xFF17CF17),
      );
      expect(
        style.foregroundColor!.resolve(<WidgetState>{}),
        const Color(0xFF022731),
      );
      expect(
        style.backgroundColor!.resolve(<WidgetState>{WidgetState.pressed}),
        WmTokens.light.primaryPressed,
      );
      expect(
        style.side!.resolve(<WidgetState>{WidgetState.focused}),
        BorderSide(color: WmTokens.light.onPrimary, width: 2),
      );
    });

    test('primary and secondary buttons are pills at least 52 high', () {
      final ThemeData theme = WmTheme.light();
      for (final ButtonStyle? style in <ButtonStyle?>[
        theme.filledButtonTheme.style,
        theme.outlinedButtonTheme.style,
      ]) {
        expect(
          style!.minimumSize!.resolve(<WidgetState>{}),
          const Size(48, 52),
        );
        expect(style.shape!.resolve(<WidgetState>{}), isA<StadiumBorder>());
      }
    });

    test('the text button keeps a 48 x 48 touch target', () {
      final ButtonStyle style = WmTheme.light().textButtonTheme.style!;
      expect(style.minimumSize!.resolve(<WidgetState>{}), const Size(48, 48));
      expect(
        WmTheme.light().materialTapTargetSize,
        MaterialTapTargetSize.padded,
      );
    });

    test('fields are at least 48 high, with 8 dp corners; cards 12', () {
      final ThemeData theme = WmTheme.light();
      expect(theme.inputDecorationTheme.constraints!.minHeight, 48);
      final OutlineInputBorder field =
          theme.inputDecorationTheme.enabledBorder! as OutlineInputBorder;
      expect(field.borderRadius, const BorderRadius.all(Radius.circular(8)));
      final RoundedRectangleBorder card =
          theme.cardTheme.shape! as RoundedRectangleBorder;
      expect(card.borderRadius, const BorderRadius.all(Radius.circular(12)));
    });

    test('icons are 24 px', () {
      expect(WmTheme.light().iconTheme.size, 24);
    });

    test('type follows the brief, in Poppins, with no inherited spacing', () {
      final TextTheme text = WmTheme.light().textTheme;
      expect(text.bodyMedium!.fontFamily, WmType.fontFamily);
      expect(text.bodyMedium!.letterSpacing, 0);
      expect(text.displayLarge!.fontSize, 32);

      for (final (TextStyle style, double size, double line, FontWeight weight)
          in <(TextStyle, double, double, FontWeight)>[
            (WmType.display, 32, 40, FontWeight.w600),
            (WmType.title, 22, 28, FontWeight.w600),
            (WmType.heading, 17, 24, FontWeight.w500),
            (WmType.body, 15, 22, FontWeight.w400),
            (WmType.caption, 13, 18, FontWeight.w400),
            (WmType.button, 15, 20, FontWeight.w600),
          ]) {
        expect(style.fontSize, size);
        expect(style.fontSize! * style.height!, closeTo(line, 0.001));
        expect(style.fontWeight, weight);
        expect(style.fontFamily, WmType.fontFamily);
      }
    });

    test("iPhone gets no ripple; Android keeps Flutter's default", () {
      expect(
        WmTheme.light(platform: TargetPlatform.iOS).splashFactory,
        same(NoSplash.splashFactory),
      );
      expect(
        WmTheme.light(platform: TargetPlatform.android).splashFactory,
        isNot(same(NoSplash.splashFactory)),
      );
    });
  });

  group('WmSize', () {
    test('spacing is the 4-point grid, plus 20 for the screen edges', () {
      expect(
        <double>[
          WmSize.xxs,
          WmSize.xs,
          WmSize.sm,
          WmSize.md,
          WmSize.lg,
          WmSize.xl,
        ],
        <double>[4, 8, 12, 16, 24, 32],
      );
      expect(WmSize.screen, 20);
    });

    test('touch targets are 48 and buttons 52', () {
      expect(WmSize.touchTarget, 48);
      expect(WmSize.button, 52);
      expect(WmSize.icon, 24);
    });
  });

  group('WmMotion', () {
    testWidgets('is 200 ms, or none when the phone reduces motion', (
      WidgetTester tester,
    ) async {
      Duration? found;
      Widget probe({required bool reduce}) {
        return MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Builder(
            builder: (BuildContext context) {
              found = WmMotion.of(context);
              return const SizedBox.shrink();
            },
          ),
        );
      }

      await tester.pumpWidget(probe(reduce: false));
      expect(found, const Duration(milliseconds: 200));

      await tester.pumpWidget(probe(reduce: true));
      expect(found, Duration.zero);
    });
  });
}
