# AI usage

Where I used AI, what I gave it, what it produced, and what I changed.

## 1. Design tokens (`packages/wm_ui`)

**What I gave it**

- Wiremit's palette: Malachite, Daintree and Jagged Ice.
- The six text styles: size, line height, weight, and what each is for.
- The brief's spacing, radii, touch targets, button height and motion.

**What it produced**

- The theme files: `wm_tokens.dart`, `wm_type.dart`, `wm_metrics.dart`,
  `wm_theme.dart` and `contrast.dart`.
- The contrast and theme tests in `packages/wm_ui/test`.
- The colours the palette doesn't give: a text-green, status colours, greys
  and the dark theme, each with its contrast checked.

**What I changed after**

- The app declares the fonts, not the package.
- Spacing moved into `WmSize`, with the other sizes.
- I removed a tabular-figures widget and a font-licence helper.
- Screens picked tokens by look, not role, and dark mode was flat. I had it
  fix both. The list is in
  [DECISIONS.md](DECISIONS.md#what-i-changed-from-the-first-ai-generated-pass).

## 2. App errors

**What I gave it**

- The Activity tab crashed with a `ProviderNotFoundException`: provider's
  InheritedWidget lookup found no `Provider<MockTransactionRepository>`.
- Home showed its error state on launch.

**What it found and fixed**

- Activity looked up the mock class, but `app.dart` registers the
  `TransactionRepository` interface. It now reads the interface, so no
  screen names a mock.
- The mock data folder, `assets/mock/`, wasn't declared in `pubspec.yaml`.
  Loading it threw, so Home showed the failure. Declaring it fixed both
  screens' data.

## 3. Profile page

**What I gave it**

- Identity shouldn't stay on Home once it's verified.
- Profile should show it as a simple row, with a dark/light switch and a
  link to a component library of everything in `wm_ui`.

**What it produced**

- Home drops the Identity tile once verified. The card tile takes the row.
- `ProfileScreen`: an Identity row with a status pill, a Dark mode switch
  that's saved, and a Component library link. It replaced a placeholder
  that wrapped its own `MaterialApp`.
- `WmGallery` in `wm_ui`: every colour pair with its live contrast, the
  type scale, and each component in its main states.
- A `trailing` slot on `WmLinkRow`, for the status pill.

## 4. CI workflow

**What I gave it**

- My workflow, copied from another project, and the go-ahead to fix it.

**What it found and fixed**

- `flutter test` fails with no `test/` folder. The app's test step now
  runs only once a `*_test.dart` file exists.
- The build artifacts are `wiremit-android` and `wiremit-ios-unsigned`.
- It ran every check locally first: format, analyze and the `wm_ui` tests
  all pass.

## 5. Documentation

**What I gave it**

- The design patterns I used, where, and why.
- The decisions I made, and my reasons.

**What it produced**

- `README.md`, `DECISIONS.md` and this file.

**What I changed after**

- I reordered and renamed the sections.
- I filled in what it couldn't know: the device I measured on, the SDK
  version and similar values.
