# Decisions

## The colour palette

### Where it comes from

Wiremit's brand has three colours, taken from Brandfetch's profile for
wiremit.com ([brandfetch.com/wiremit.com](https://brandfetch.com/wiremit.com)):

| Name | Hex | Where I use it |
|---|---|---|
| Malachite | `#17CF17` | The main button, the on switch, green figures on the balance card |
| Daintree | `#022731` | All text, the balance card, and the dark theme's surface |
| Jagged Ice | `#C5EAD6` | The selected tab, a selected chip, the progress track |

I kept all three exactly as they are. A test (`keeps Wiremit's three brand
colours exact`) fails if one changes.

### The problem with the green

Malachite is a bright, light green. Against white it is only **2.11:1**,
and text needs 4.5:1 (WCAG 1.4.3). So:

- White text on a green button fails.
- Green text on a white screen fails.

I could have darkened the green until white text passed, but then it would
stop looking like Wiremit. So I kept the green and worked around it:

1. **Daintree on green.** The primary button is a green pill with a
   Daintree label: 7.46:1 in both themes. Wiremit's two main colours,
   together, on its most important control.
2. **A second green for text.** `primaryText` (`#0A6B25` light, `#45DC45`
   dark) is the same hue, darkened in light mode until it passes on white
   (6.68:1) and on Jagged Ice (5.13:1). Links, text buttons, focus rings and
   selected text use it.
3. **Material's `primary` is the text-green.** Material paints `primary` as
   thin marks on surfaces: radio dots, checkboxes, the cursor, a selected
   date. With the bright green there, they would all be 2.1:1. So
   `ColorScheme.primary` is the text-green, and the bright green goes in
   `primaryContainer`, Material's role for large fills with text on top.
   Stock widgets come out readable without fixing each screen.
4. **Daintree is the ink.** Body text is Daintree, not black (15.71:1 on
   white), so the text and the brand belong together. It is also the
   balance card and the snack bar, and the dark theme is built on it: the
   dark surface is Daintree itself.
5. **Greys that lean towards Daintree.** The page, lines, field edges and
   secondary text share Daintree's blue-green hue (about 193°), so they sit
   with the brand instead of looking warm or flat grey beside it.

### Why these hues for a money app

- **Green for the action.** The main thing people do is send money home.
  Green reads as go, safe and done, and it is Wiremit's colour.
- **Deep blue-green for the frame.** Daintree is calm and dark, close to
  the navies finance apps lean on. It reads as serious and steady, which
  matters when people trust an app with their money.
- **Status colours that mean what people expect.**
  - Paid and Active are a deeper green than the brand (`#12803A`), so a
    status never looks like a button.
  - Pending is amber with Daintree text: waiting, not wrong.
  - Failed is red.
  - Cancelled gets no colour (text secondary on a muted surface): it is
    final, but nothing went wrong, and colour is for things that need
    attention.
- **Colour is never the only signal.** Every status chip shows its word,
  and the selected tab changes weight and gets an indicator (WCAG 1.4.1).
  This matters here: the success green and the error red have almost the
  same lightness (1.04:1), so someone with red-green colour blindness can't
  tell them apart by colour alone.

### Contrast

Text needs 4.5:1 (WCAG 1.4.3). The parts of a control you need to see, such
as a field's edge, need 3:1 (WCAG 1.4.11). `theme_test.dart` checks every
pair below, and more, in both themes.

| Pair | Needs | Light | Dark |
|---|---|---|---|
| Body text on the page | 4.5:1 | 14.46 | 15.91 |
| Body text on a card | 4.5:1 | 15.71 | 13.93 |
| Secondary text on a card | 4.5:1 | 6.82 | 7.37 |
| Cancelled chip | 4.5:1 | 5.82 | 6.16 |
| Primary button label on green | 4.5:1 | 7.46 | 7.46 |
| Same, pressed | 4.5:1 | 5.60 | 8.66 |
| Links and text buttons on a card | 4.5:1 | 6.68 | 8.66 |
| Text-green on the tint | 4.5:1 | 5.13 | 6.29 |
| Selected tab on its indicator | 4.5:1 | 12.05 | 8.75 |
| Balance on the balance card | 4.5:1 | 15.71 | 12.00 |
| Green figures on the balance card | 4.5:1 | 7.46 | 5.70 |
| Paid chip | 4.5:1 | 5.96 | 7.60 |
| Pending chip | 4.5:1 | 6.03 | 8.68 |
| Failed chip | 4.5:1 | 5.91 | 7.59 |
| Field edge on the page | 3:1 | 3.92 | 4.31 |
| Focused field edge | 3:1 | 6.15 | 9.89 |
| Error edge on a card | 3:1 | 5.24 | 5.76 |

### Trade-offs I accepted

- **The green button against the page is 1.94:1.** WCAG doesn't ask a
  button's fill to stand out from the page when its label identifies it,
  and the label is 7.46:1. Keyboard focus adds a 2 dp Daintree ring inside
  the pill.
- **Amber is a fill only.** `#F2A100` is too light for icons or text on a
  light screen, so those use the darker `warningText`.
- **Dialogs, sheets and snack bars use the card radius (12).** The brief
  gives three radii, and adding a fourth would be guessing.
