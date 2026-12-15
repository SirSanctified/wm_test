# AI usage

Where I used AI on this take-home, what I gave it and what it produced.

## The design system (`packages/wm_ui`)

**What I gave it:** the colour palette and the UI tokens from the brief:

- Poppins, with the six text styles and their sizes, line heights and
  weights
- the 4-point spacing grid and the 20 dp screen padding
- the radii, the 48 x 48 touch target and the 52 dp buttons
- the motion (200 ms, ease-out, respecting reduce motion)
- the icon style and the rules for buttons, inputs and status chips

**Why:** to generate the reusable design system for the whole app quickly,
so every screen takes its colours, type and sizes from one place.

**What it produced:** `WmTokens` (the light and dark colours by role),
`WmType`, `WmSize`, `WmRadius`, `WmMotion`, `WmTheme`, and the contrast
tests. It also filled in the colours the palette doesn't give, such as a
darker green for text, the status colours, the greys and the dark theme,
and measured their contrast.

**What I changed after the first version:** the app now declares the fonts
instead of the package, spacing sits in `WmSize` with the other sizes, and I
removed a widget for tabular figures and a font-licence helper.
