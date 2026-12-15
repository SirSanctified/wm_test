# Wiremit take-home

A Flutter app for the Wiremit mobile developer take-home, for Android and
iOS.

- [DECISIONS.md](DECISIONS.md): why I made the choices I did, starting with
  the colour palette.
- [AI_USAGE.md](AI_USAGE.md): where I used AI, what I gave it and what it
  produced.

## Layout

```
assets/fonts/      Poppins Regular, Medium and SemiBold, and its licence
packages/wm_ui/    the design system: colours, type, sizes, motion, theme
```

## Design system: wm_ui

Every screen takes its colours, type and sizes from `packages/wm_ui`, never
raw values. The app depends on it by path:

```yaml
dependencies:
  wm_ui:
    path: packages/wm_ui
```

and builds its themes from it:

```dart
MaterialApp(
  theme: WmTheme.light(),
  darkTheme: WmTheme.dark(),
  themeMode: themeMode,
)
```

| File | What it holds |
|---|---|
| `wm_tokens.dart` | `WmTokens`: every colour by role, light and dark. `WmTone` for statuses. |
| `wm_type.dart` | `WmType`: the brief's six text styles. |
| `wm_metrics.dart` | `WmSize` (spacing and fixed sizes), `WmRadius`, `WmMotion`. |
| `wm_theme.dart` | `WmTheme.light()` and `.dark()`: the `ColorScheme` and component themes. |
| `contrast.dart` | `contrastRatio()`, the WCAG formula the tests use. |

### Colour

Read colours from the theme, by role:

```dart
final WmTokens t = WmTokens.of(context);
Text('Paid', style: WmType.caption.copyWith(color: t.tone(WmTone.success).onTint));
```

Status colours come from `WmTokens.tone()`:

| Status | Tone |
|---|---|
| Pending | `WmTone.warning` |
| Paid, Active | `WmTone.success` |
| Failed | `WmTone.error` |
| Cancelled | `WmTone.neutral` (text secondary) |

Why these colours, and the contrast of every pair, are in
[DECISIONS.md](DECISIONS.md).

### Type

The app declares Poppins in its `pubspec.yaml`; `WmType` refers to it by the
family name `Poppins`, so the two must match:

```yaml
flutter:
  fonts:
    - family: Poppins
      fonts:
        - asset: assets/fonts/Poppins-Regular.ttf
          weight: 400
        - asset: assets/fonts/Poppins-Medium.ttf
          weight: 500
        - asset: assets/fonts/Poppins-SemiBold.ttf
          weight: 600
```

| Style | Size/line | Weight | Used for |
|---|---|---|---|
| `WmType.display` | 32/40 | SemiBold | Amounts and balances |
| `WmType.title` | 22/28 | SemiBold | Screen titles, liveness prompts |
| `WmType.heading` | 17/24 | Medium | Section headings, app bar |
| `WmType.body` | 15/22 | Regular | Default text |
| `WmType.caption` | 13/18 | Regular | Hints, labels, metadata |
| `WmType.button` | 15/20 | SemiBold | Buttons |

- Flutter's `height` is a multiple of the font size, so 32/40 is written
  `height: 40 / 32`.
- Every style sets `leadingDistribution: even`. Poppins's own metrics are
  top-heavy (1,050 units above the baseline, 350 below), and without this
  the text sits low in a 52 dp button.
- Every style sets `letterSpacing: 0`, so Material's default tracking can't
  leak in when `ThemeData` merges the styles.
- Poppins has no tabular figures (no `tnum` feature), so amounts use its
  own digits.

### Sizes, shape and motion

| Name | Value | Used for |
|---|---|---|
| `WmSize.xxs` | 4 | Between an icon and its label |
| `WmSize.xs` | 8 | Between a label and its field |
| `WmSize.sm` | 12 | Between rows in a group |
| `WmSize.md` | 16 | Inside cards, between groups |
| `WmSize.lg` | 24 | Between sections, inside buttons |
| `WmSize.xl` | 32 | Above a screen's main action |
| `WmSize.screen` | 20 | Left and right screen edges |
| `WmSize.touchTarget` | 48 | Smallest touch target, both ways |
| `WmSize.button` | 52 | Primary and secondary button height |
| `WmSize.icon` | 24 | Icons |
| `WmSize.iconStroke` | 1.5 | Outlined icon stroke |
| `WmSize.border` | 1.5 | Field and outline button edges |
| `WmSize.borderFocused` | 2 | Focused edges and focus rings |
| `WmRadius.input` | 8 | Text fields |
| `WmRadius.card` | 12 | Cards, dialogs, sheets, snack bars |
| `WmRadius.pill` | 999 | Buttons and chips |

- **Motion:** `WmMotion.duration` is 200 ms and `WmMotion.curve` is
  ease-out. Widgets use `WmMotion.of(context)`, which is zero when the
  phone's Reduce Motion or Remove Animations setting is on.
- **Touch targets:** the theme also sets `MaterialTapTargetSize.padded`, so
  small Material controls get 48 x 48 of tappable area.
- **Icons:** outlined, 24 px. The brief's 1.5 px stroke is finer than
  Material Icons (2 dp strokes). The theme sets `weight: 300`, which only
  variable icon fonts such as Material Symbols use; check it against the
  spec, or use SVG icons drawn at `WmSize.iconStroke`.

### What the theme does, and what the components will

The theme styles Material's own widgets: filled, outlined and text buttons
as pills, fields with 8 dp corners and their error below, chips, switches,
cards, dialogs, sheets, snack bars and navigation. Three things are layout
rather than style, so they are components still to come:

- **Labels above fields:** a Text over the TextField, not `labelText`.
- **Status chips:** coloured by `WmTokens.tone()`.
- **Wallet buttons:** Apple's and Google's own buttons and assets, as their
  guidelines require, never restyled with these tokens.

## Tests

```
cd packages/wm_ui
flutter test
```

- `theme_test.dart` checks every colour pair in both themes against WCAG
  (4.5:1 for text, 3:1 for control edges), plus the button, field, type and
  size values from the brief.
- `contrast_guideline_test.dart` draws real widgets in both themes and runs
  Flutter's `textContrastGuideline` over them.
