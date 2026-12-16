# Decisions

## The colour palette

### Where it comes from

Wiremit's three brand colours, from Brandfetch
([brandfetch.com/wiremit.com](https://brandfetch.com/wiremit.com)). I kept
them exact. A test (`keeps Wiremit's three brand colours exact`) fails if
one changes.

| Name       | Hex       | Where I use it                                                    |
| ---------- | --------- | ----------------------------------------------------------------- |
| Malachite  | `#17CF17` | The main button, the on switch, green figures on the balance card |
| Daintree   | `#022731` | All text, the balance card, and the dark theme's surface          |
| Jagged Ice | `#C5EAD6` | The selected tab, a selected chip, the progress track             |

### The problem with the green

Malachite is 2.11:1 on white. Text needs 4.5:1 (WCAG 1.4.3). Darkening it
would stop it looking like Wiremit, so I kept it and worked around it:

1. **Daintree on green.** The main button is a green pill with a Daintree
   label: 7.46:1 in both themes.
2. **A second green for text.** `primaryText` (`#0A6B25` light, `#45DC45`
   dark) is the same hue. It passes on white (6.68:1) and on Jagged Ice
   (5.13:1). Links, text buttons and focus rings use it.
3. **Material's `primary` is the text-green.** Material draws `primary` as
   thin marks: checkboxes, the cursor, radio dots. The bright green goes in
   `primaryContainer`, the role for fills. Stock widgets pass without
   per-screen fixes.
4. **Daintree is the ink.** Body text (15.71:1 on white), the balance card,
   the snack bar and the dark surface.
5. **Greys lean towards Daintree** (hue about 193°), so they sit with the
   brand instead of looking flat.

### Why these hues for a money app

- **Green for the action.** It reads as go, safe and done. It's Wiremit's
  colour.
- **Daintree for the frame.** Calm and serious, like the navies finance
  apps use.
- **Status colours mean what people expect.** Paid and Active are a deeper
  green (`#12803A`), so a status never looks like a button. Pending is amber
  with Daintree text. Failed is red. Cancelled gets no colour: it's final,
  but nothing went wrong.
- **Colour is never the only signal.** Every status shows its word, and the
  selected tab changes weight (WCAG 1.4.1). Success green and error red
  have almost the same lightness (1.04:1), so colour alone fails
  colour-blind users.

### Contrast

Text needs 4.5:1 (WCAG 1.4.3). Control edges need 3:1 (WCAG 1.4.11).
`theme_test.dart` checks every pair below, and more, in both themes.

| Pair                              | Needs | Light | Dark  |
| --------------------------------- | ----- | ----- | ----- |
| Body text on the page             | 4.5:1 | 14.46 | 17.04 |
| Body text on a card               | 4.5:1 | 15.71 | 13.93 |
| Secondary text on a card          | 4.5:1 | 6.82  | 8.06  |
| Cancelled chip                    | 4.5:1 | 5.82  | 5.72  |
| Primary button label on green     | 4.5:1 | 7.46  | 7.46  |
| Same, pressed                     | 4.5:1 | 5.60  | 8.66  |
| Links and text buttons on a card  | 4.5:1 | 6.68  | 8.66  |
| Text-green on the tint            | 4.5:1 | 5.13  | 5.18  |
| Selected tab on its indicator     | 4.5:1 | 12.05 | 7.22  |
| Balance on the balance card       | 4.5:1 | 15.71 | 9.81  |
| Green figures on the balance card | 4.5:1 | 7.46  | 4.66  |
| Paid chip                         | 4.5:1 | 5.96  | 7.60  |
| Pending chip                      | 4.5:1 | 6.03  | 8.68  |
| Failed chip                       | 4.5:1 | 5.91  | 7.59  |
| Field edge on the page            | 3:1   | 3.92  | 5.54  |
| Focused field edge                | 3:1   | 6.15  | 10.59 |
| Error edge on a card              | 3:1   | 5.24  | 5.76  |

### Trade-offs I accepted

- **The green button is 1.94:1 against the page.** WCAG doesn't require
  it when the label (7.46:1) identifies the button. Keyboard focus adds a
  2 dp Daintree ring.
- **Amber is a fill only.** It's too light for text or icons, so those use
  `warningText`.
- **Dialogs, sheets and snack bars use the card radius (12).** The brief
  gives three radii. A fourth would be a guess.

### What I changed from the first, AI-generated pass

The tokens were sound. The problems were in how screens used them, and in
dark mode, where the tests check text but not shapes.

- **Tokens picked by look, not role.** The balance card, card face and
  Activity summary used `text`, which turns near-white in dark mode. They
  now use `brand`, `onBrand` and `onBrandMuted`, dark in both themes.
- **Fills used as text.** Labels in `disabledFill`, text on its own colour
  (1:1), text at 6% opacity (1.1:1). Now `textSecondary`: 6.8:1 or more.
- **The bright green as thin marks and small text.** Icons and step numbers
  on Jagged Ice (1.6:1). Code-box edges, the selected row's border, the KYC
  step label, Upload a file and two spinners (2.1:1 on white). All now
  `primaryText`.
- **Disabled colours on enabled things:** avatars, captions, the camera
  panel. Now the neutral tone, 4.5:1 or more.
- **Dark mode read as one flat sheet.** Cards were 1.14:1 against the page,
  edges 1.46:1, the brand card 1.49:1, tints 1.38:1. I kept Daintree as the
  surface and moved the rest: now 1.22, 2.0, 1.96 and 1.67. The cost: green
  figures on the brand card fell from 5.70 to 4.66. Still a pass.
- **Status colours mean status.** Active uses the success tone, Frozen the
  neutral one. Transaction subtitles were green on every row, failed ones
  too. Now they're secondary text.

## Performance

### Activity loads 40 rows at a time, as you scroll

**Decision.** The seed holds 1,000 transactions. Activity asks for 40. The
next 40 load when less than 800 px of list is left, about ten rows before
the end.

**Why.**

- Most people check the last few transfers. Loading all 1,000 spends time
  and memory on rows nobody looks at.
- 40 rows fill about two tall screens, so the first page shows at once.
- The next page usually arrives before you reach the end.
- `ListView.builder` only builds the rows on screen, so scrolling stays
  smooth however many are loaded.
- A next-page request during a load is dropped (`droppable`). A new search
  cancels the old one (`restartable`). A late page for an old query is
  thrown away.
- It pages like a real API (`limit` and a `before` cursor). Switching to
  the server changes nothing on screen.

### An in-app cache, so Activity doesn't redo work

**Decision.** The mock repository parses the transactions once and keeps
them in memory. Every later call filters that list. The Activity tab stays
alive between visits. It reloads only when the history changes: a new
transfer fires `changes`, and the list refreshes quietly, keeping its rows
on screen.

**Why.**

- Reading and parsing 500 KB of JSON is the expensive part. Repeating it on
  every visit would waste time and battery on an unchanged list.
- Home and Activity share the one parsed list.
- A failed load isn't cached, so the next visit tries again.
- Each request still waits a simulated 800 ms, so loading states stay
  real.
- A real app would do the same with an HTTP cache or a local database,
  checked against the server's latest change.

### `Isolate.run` for the two heavy jobs

**Decision.** Two jobs run on a background isolate:

- Decoding the 500 KB transactions JSON (`transaction_repository.dart`).
- PBKDF2 for the PIN: 600,000 rounds, about a second on a phone
  (`pin_hasher.dart`).

**Why.**

- On the UI thread, both would drop frames. The skeleton would stutter, and
  the keypad would freeze mid-tap.
- `Isolate.run` starts, runs and closes in one call. There's no worker to
  manage.
- Each job sends only plain values: a string, a list of bytes, an int. The
  functions are static, so they can't capture `this` and copy a repository.
- Light work stays on the UI thread. Filtering 1,000 rows in memory is
  quick, and starting an isolate would cost more than it saves.

## Where the screens differ from the wireframes

The wireframes set what each screen holds and its order, and that's kept.
Below is every place I didn't follow them, and why. Add to wallet differs
most, on purpose: Apple's and Google's rules shape that flow.

### Dashboard (screen 1)

- **Identity leaves Home once verified, and becomes a row in Profile.**
  Once it's done, it serves no purpose on the dashboard.

### Card details (screen 2)

- **"Wiremit Visa" and a status pill on the card face, no Status row.** A
  Status row would say the same thing twice.
- **The card ends 4147, not 4417.** The number comes from the seeded
  wallet.json, so every screen agrees.
- **Show details needs the PIN, then shows the number and CVV for 30
  seconds.** An unlocked phone in someone else's hand shouldn't reveal the
  card. The details also hide when the app goes to the background.
- **Limits says it isn't built yet.** Limits weren't in the brief. The
  button keeps the row as designed.
- **One wallet entry for this phone, not the Apple button plus an Android
  line.** A phone can only add to its own wallet. iPhone gets Apple's row
  selector, which Apple asks for when a screen comes before its sheet.
  Android gets a stand-in, because Google's artwork is for real support
  only.
- **The payment switches say "Paused while your card is frozen".**
  Otherwise the switches and the freeze would seem to disagree.

### Add to wallet (screen 3)

- **The code is checked on its own page, then the wallet's sheet adds the
  card.** Apple and Google require the add to happen in their own sheet, so
  one "Verify and add card" button can't do both.
- **No terms checkbox.** The wallet's sheet shows the issuer's terms with
  its own Agree. A checkbox first would mean agreeing twice.
- **No card summary on the code page.** The wallet's sheet shows the card
  right after. The code page names its purpose instead.
- **The number shows as "ending 0123", not `+263 77 *** 4567`.** The last
  four digits are enough to recognise, and a screenshot leaks less.
- **Back in the app bar, not a Cancel link.** It's each platform's usual way
  out, and it doesn't compete with Verify.

### Review and submit (screen 6)

- **A bad photo shows its problem ("Too dark", "Glare"), and the main button
  becomes "Retake the …" with "Submit anyway" under it.** Catching it now
  saves a rejection an hour later. The check can be wrong, so it never
  blocks.
- **Retake on the selfie redoes the whole liveness check.** The selfie is
  only trusted because the check took it.
- **Thumbnails open full size.** At 64 points you can't tell if a document
  is readable.
- **Consent starts unticked each time.** After a Retake the photos are new.
- **"deleted once you submit or cancel", not "once submitted".** Cancelling
  deletes them too, and saying so answers the obvious worry.
- **Rows are outlined, not grey.** That matches the rest of the app, and the
  outline turns red to point at a bad photo.
