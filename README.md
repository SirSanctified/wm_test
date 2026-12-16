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

## Task 2: Reusable components and patterns

Code is split by feature (`lib/features/`), with the shared models,
repositories and blocs in `lib/core/` and plugin wrappers in
`lib/services/`. Each pattern below is used for one reason:

| Pattern                                 | Where                                                                                                                                                                                        | Why                                                                                                                                                                                                                           |
| --------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Repository                              | `PinRepository`, `WalletRepository`, `TransactionRepository`, `CardRepository`, `KycRepository`, `OtpRepository` (`lib/core/models/`)                                                        | Screens and cubits ask for data by what it means, not where it lives. Moving from the mock JSON to the live API changes the repository, not a screen.                                                                         |
| Adapter                                 | `lib/services/`: `FlutterSecretStore`, `SecureSettingsStore`, `PluginCameraService`, `LocalAuthBiometricService`, `PluginFilePickService`, `PermissionHandlerService`, `ChannelPlatformInfo` | Each plugin hides behind a small interface the app owns. Swapping or upgrading a plugin touches one file, and tests pass fakes instead of platform channels.                                                                  |
| Strategy                                | Event transformers in `lib/core/bloc/transformers.dart`: `restartable` for Activity search, `droppable` for next page, `sequential` for liveness. Also `WmPinSheet`'s `onSubmit`             | What happens when an event arrives mid-work is a policy chosen per handler, not code written into each one. The PIN sheet doesn't know how a PIN is checked; the caller passes that in.                                       |
| State management: BLoC                  | Cubits: `HomeCubit`, `CardCubit`, `OtpCubit`, `SettingsCubit`, `IdentityCubit`, `KycFlowCubit`, `CameraPermissionCubit`. Blocs: `ActivityBloc`, `LivenessBloc`                               | Immutable state outside the widgets, testable without a screen. A Cubit where changes are plain method calls; a Bloc where event timing matters (search as you type, a countdown, the camera and taps all feeding one state). |
| Composition root (dependency injection) | `lib/app/app.dart` (`RepositoryProvider`, `BlocProvider`) and `lib/main.dart`                                                                                                                | One place decides which implementation each interface gets. Going live means changing one line there.                                                                                                                         |
| DTO and mapper                          | `TransactionDto` with `transaction_mapping.dart`, `WalletDto.toDomain()`                                                                                                                     | The JSON's shape stays at the edge. A renamed API field is fixed in the mapper, and the rest of the app only sees domain types.                                                                                               |
| Observer                                | Streams: `watchCard()`, `statusChanges()`, `hasPinChanges()`. `AppBlocObserver` for logs                                                                                                     | The KYC flow writes and Home and Profile read, without knowing about each other. Every state change and error is logged in one place.                                                                                         |
| Sealed result types                     | `SubmitResult`, `WalletAddResult`, `UploadCheck`, `WmPinSheetResult`, `Transaction`, the Bloc events                                                                                         | Every outcome has to be handled: the compiler flags a `switch` that forgets "offline" or "too many tries".                                                                                                                    |
| Facade                                  | `confirmPin()` in `lib/features/confirm_pin.dart`                                                                                                                                            | One call asks for and checks the PIN. Screens never set up the sheet or touch `PinRepository` themselves.                                                                                                                     |
| Optimistic update                       | `CardCubit.setFrozen()` and `setControl()`                                                                                                                                                   | The switch moves at once, and moves back with a message if the server says no. Waiting for a slow network would feel broken.                                                                                                  |
| Design tokens                           | `WmTokens` (a `ThemeExtension`) in `packages/wm_ui`                                                                                                                                          | Colours are picked by role, not value, so light and dark mode and the contrast tests all live in one place.                                                                                                                   |

### Design system: wm_ui

Every screen takes its colours, type and sizes from `packages/wm_ui`, never
raw values. To see every token and component live, in either theme, open
Profile → Component library (`WmGallery`). The app depends on it by path:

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

| File              | What it holds                                                            |
| ----------------- | ------------------------------------------------------------------------ |
| `wm_tokens.dart`  | `WmTokens`: every colour by role, light and dark. `WmTone` for statuses. |
| `wm_type.dart`    | `WmType`: the brief's six text styles.                                   |
| `wm_metrics.dart` | `WmSize` (spacing and fixed sizes), `WmRadius`, `WmMotion`.              |
| `wm_theme.dart`   | `WmTheme.light()` and `.dark()`: the `ColorScheme` and component themes. |
| `contrast.dart`   | `contrastRatio()`, the WCAG formula the tests use.                       |

### Colour

Read colours from the theme, by role:

```dart
final WmTokens t = WmTokens.of(context);
Text('Paid', style: WmType.caption.copyWith(color: t.tone(WmTone.success).onTint));
```

Status colours come from `WmTokens.tone()`:

| Status       | Tone                              |
| ------------ | --------------------------------- |
| Pending      | `WmTone.warning`                  |
| Paid, Active | `WmTone.success`                  |
| Failed       | `WmTone.error`                    |
| Cancelled    | `WmTone.neutral` (text secondary) |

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

| Style            | Size/line | Weight   | Used for                        |
| ---------------- | --------- | -------- | ------------------------------- |
| `WmType.display` | 32/40     | SemiBold | Amounts and balances            |
| `WmType.title`   | 22/28     | SemiBold | Screen titles, liveness prompts |
| `WmType.heading` | 17/24     | Medium   | Section headings, app bar       |
| `WmType.body`    | 15/22     | Regular  | Default text                    |
| `WmType.caption` | 13/18     | Regular  | Hints, labels, metadata         |
| `WmType.button`  | 15/20     | SemiBold | Buttons                         |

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

| Name                   | Value | Used for                            |
| ---------------------- | ----- | ----------------------------------- |
| `WmSize.xxs`           | 4     | Between an icon and its label       |
| `WmSize.xs`            | 8     | Between a label and its field       |
| `WmSize.sm`            | 12    | Between rows in a group             |
| `WmSize.md`            | 16    | Inside cards, between groups        |
| `WmSize.lg`            | 24    | Between sections, inside buttons    |
| `WmSize.xl`            | 32    | Above a screen's main action        |
| `WmSize.screen`        | 20    | Left and right screen edges         |
| `WmSize.touchTarget`   | 48    | Smallest touch target, both ways    |
| `WmSize.button`        | 52    | Primary and secondary button height |
| `WmSize.icon`          | 24    | Icons                               |
| `WmSize.iconStroke`    | 1.5   | Outlined icon stroke                |
| `WmSize.border`        | 1.5   | Field and outline button edges      |
| `WmSize.borderFocused` | 2     | Focused edges and focus rings       |
| `WmRadius.input`       | 8     | Text fields                         |
| `WmRadius.card`        | 12    | Cards, dialogs, sheets, snack bars  |
| `WmRadius.pill`        | 999   | Buttons and chips                   |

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

## Task 4: Verify identity with a liveness check + Task 3: Pins/Biometrics

### PIN

- Weak PINs such as 123456 and 111111 are rejected.
- A 16-byte salt comes from `Random.secure()`. PBKDF2-HMAC-SHA256 from the cryptography package derives a 32-byte hash with **600,000:** the iteration count you settled on. OWASP's figure for this algorithm is 600,000.
- One JSON record (version, algorithm, iterations, salt, hash) is saved in flutter_secure_storage, which uses the Keychain on iOS and Keystore-backed encryption on Android.
- Checking a PIN re-derives the hash inside `Isolate.run`, so the keypad keeps animating, then compares every byte in constant time.
- Five wrong PINs lock the app for 30 seconds, doubling each time. Ten wipe the PIN and ask for a new one-time code. The count and the locked-until time live in secure storage, so restarting the app doesn't reset them.
- Face ID or fingerprint can unlock the app, but approving a transfer always needs the PIN.
- The record stores its own parameters, so the iteration count can go up later and the PIN is re-hashed after the next unlock.
- There's no Create PIN screen yet, so the practice build saves 246810 on first run (`PracticePin` in `pin_repository.dart`), and the PIN sheet says so. It passes the weak-PIN rules. Remove both once onboarding creates a real PIN.



### Identity photos

1. **Key.** On first use, the app generates a 256-bit AES key and keeps it in flutter_secure_storage.
2. **Encrypt.** Each photo is encrypted with AES-GCM from the cryptography package, with a fresh 12-byte nonce per file. The nonce, ciphertext and authentication tag are written as one `.rwenc` file in the app's private temporary folder.
3. **Camera temp file.** The camera plugin saves a JPEG before handing the photo over. The app reads it into memory, encrypts it, and deletes the original straight away.
4. **Uploads.** The file type is checked from its first bytes (JPG, PNG or PDF, not just the extension), and the size against the 5 MB limit, before encrypting.
5. **Preview.** Photos are decrypted into memory only, for the review screen. Plain copies are never written back.
6. **Delete.** Files are removed after submit, on Cancel, when the identity flow closes, and in a sweep at start-up in case the app was killed mid-flow.


### What's stored where

| Data                                       | Where                                        | Protection                 |
| ------------------------------------------ | -------------------------------------------- | -------------------------- |
| Theme, hide balance, biometrics, auto-lock | flutter_secure_storage                       | Keychain or Keystore       |
| PIN record and lockout state               | flutter_secure_storage                       | Keychain or Keystore       |
| Photo encryption key                       | flutter_secure_storage                       | Keychain or Keystore       |
| Identity photos                            | `.rwenc` files in the app's temporary folder | AES-GCM, deleted after use |
| Transfers, recipients, profile             | Mock repositories in memory                  | Not stored                 |

### Limits

- A 6-digit PIN has only 1,000,000 possible values, so the lockout does most of the protecting. The salted, slow hash matters if the record is ever copied off the phone.
- The backend is mocked, so there's no real identity review, fraud check or wallet provisioning.

## Accessibility and adaptive layouts

- **Layouts:** bottom navigation under 600 dp, a navigation rail from 600 dp, and an extended rail with two panes from 840 dp.
- **Large text:** at 200%, amounts scale down to fit their line, quick actions become a list, status tiles and activity rows stack, and tab labels stop growing at 130%. See `designs/text_200.png` under [Screens](#screens).
- **Screen readers:** every control has a label, icon-only buttons included. Liveness prompts are announced as they change.
- **Feedback and motion:** each passed liveness check gives a light haptic. With Reduce Motion on, skeletons stop shimmering and progress doesn't animate.
- **Platform detection:** a `PlatformInfo` service built on `defaultTargetPlatform`, `kIsWeb` and `availableCameras()` picks Face ID or fingerprint wording, iOS or Material controls, and the no-camera fallback.

## Task 5: Dashboard, data and performance

### Startup time

```bash
flutter run --profile --trace-startup -d [DEVICE_ID]
```

This writes `build/start_up_info.json`. Its `timeToFirstFrameMicros` value is the time to the first frame.

| Device                           | Mode    | Time to first frame |
| -------------------------------- | ------- | ------------------- |
| **Pixel 8 Pro android emulator** | profile | **1882325** ms      |


## Design notes

### UX principles, and where they show

- **Fitts's law.** Main actions are full-width pills at the bottom, where
  the thumb rests. They are 52 dp tall. Retake has a 48 dp target. Each
  quick action under the card is tappable across its whole column. The
  consent sentence ticks its box, not just the small square. PIN keys are
  at least 64 dp tall.
- **Hick's law.** Each screen has one main action. A poor photo leaves two
  choices: "Retake the photo page" or "Submit anyway". The card screen
  shows one wallet: the one this phone has.
- **Jakob's law.** People get what they know from other apps. iPhones get
  Apple's "Add to Apple Wallet" row and iOS switches. Back sits in the app
  bar. Each tab keeps its own history. The code boxes take the SMS code
  straight from the keyboard.
- **Gestalt.** Freeze, Show details and Limits sit right under the card
  they act on. The payment switches share one panel under a CARD heading.
  A bad photo turns its own row red, and the advice sits just below it.
- **Progressive disclosure.** The card number stays masked until you ask.
  Showing it needs your PIN, and it hides again after 30 seconds. "Submit
  anyway" only appears when a photo has a problem. The debug menu only
  exists in debug builds.
- **Nielsen's heuristics.** Status is always visible: "Step 3 of 3:
  Review", "Checking…" on each photo, the resend countdown. Errors are
  prevented: photos are checked before they're sent, and weak PINs are
  refused. Errors say what to do next: "Hold your phone closer so the
  document fills the frame."

### Designing for trust

In the wallet flow:

- The code page says why it's asking: "before your card goes into Apple
  Wallet". It says where the code went: the number ending 0123.
- The wallet's own sheet shows the terms and the Agree button. People
  trust Apple's and Google's screens. Our button never copies theirs.
- The app is honest: "Practice app: adding to the wallet is simulated."
- A failure says nothing changed, and lists two things to try.
- Freeze moves at once. If the server says no, it moves back and says so.

In the identity flow:

- The intro says why and how long: before your first transfer, about two
  minutes.
- It says where the photos go: encrypted on this phone, and deleted when
  you submit or cancel. Both are true: the vault uses AES-256-GCM, and
  cancelling deletes the files.
- Consent is a box you tick yourself. It starts unticked every time.
- It sets expectations: "Usually within an hour. We'll let you know."

Secrets stay out of sight. The balance starts hidden, until you tap the
eye. Card details hide when the app goes to the background. They never
enter app state, so they never reach the logs.

### Palette and contrast

- I kept Wiremit's three brand colours exactly: Malachite `#17CF17`,
  Daintree `#022731` and Jagged Ice `#C5EAD6`. A test fails if one changes.
- Malachite is only 2.11:1 on white. So it's never text. It's a fill, with
  Daintree text on top (7.46:1).
- Text and thin marks use a darker green of the same hue (`primaryText`,
  6.68:1 on white).
- Daintree is the ink, the balance card and the dark surface. The greys
  lean towards it.
- Status colours only mean status. Each status also shows a word. Red and
  green have almost the same lightness, so colour is never the only signal.

How I checked:

- `contrastRatio()` in `wm_ui` is the WCAG formula.
- `theme_test.dart` checks every text pair for 4.5:1 and every control edge
  for 3:1, in both themes.
- Profile → Component library shows each pair's live ratio.
- Dark mode passed on text but looked flat. Cards were 1.14:1 against the
  page. I retuned it around Daintree. Cards are now 1.22:1, card hairlines
  2:1 and tints 1.67:1. Field edges stay above 3:1.
- The full table is in [DECISIONS.md](DECISIONS.md).

### Apps I want to match

- **Wise.** It shows the fee and the arrival time before you commit. Each
  step asks one thing. That's the bar for Send.
- **Monzo.** Freezing a card is one tap, and it's instant. Its words are
  plain and kind. Our Freeze and our error messages aim for both.
- **Revolut.** Card controls are simple switches: contactless, online,
  ATM. They apply at once. Our Card section follows that.

### A deliberate deviation

Wireframe 1 puts "Verify your identity to unlock your card" on the
dashboard. Home shows identity only until it's verified. After that, Home
drops it. Profile shows it as a simple row with a Verified pill.

Once verified, there's nothing left to do. On the dashboard it would serve
no purpose. It would only take space from the balance, the card and recent
activity. Profile is where people look for account details.

Every other deviation, with its reason, is in [DECISIONS.md](DECISIONS.md).

### Form versus function

- **The card keeps a real card's shape** (85.6 × 54 mm). So its text stops
  growing at 130%. Screen readers still get the full details.
- **The brand green stays exact,** even though it fails as text. I kept
  the form and moved text to a darker green.
- **Dark mode's brand card got lighter** to stand apart from the page. The
  green figures on it fell from 5.70:1 to 4.66:1. That still passes, so I
  took it.
- **The review rows are outlined, not grey** as in the wireframe. That
  matches the rest of the app. The outline turns red to point at a bad
  photo.
- **Our wallet button is plain.** Apple's and Google's artwork is only for
  real wallet support.

How I decided: if a choice changes whether someone can read, reach or
trust something, function wins. Otherwise the brand and the wireframe win.


## Task 6: Tests and dependency management

Each package does one job. Plugins sit behind the adapters in
`lib/services/`, so swapping one touches one file.

| Package                  | Where                                                                           | Why                                                                                               | Without it                                                           |
| ------------------------ | ------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------- |
| `flutter_bloc`           | Every cubit and bloc; `RepositoryProvider` and `BlocProvider` in `app/app.dart` | State management and dependency injection in one package. `BlocObserver` logs every state change. | Screens would hold their own state and build their own repositories. |
| `material_ui`            | Every screen, and `wm_ui`                                                       | Flutter's official Material library, as its own package. `WmTheme` styles its widgets.            | Every button, switch, sheet and the theme would be hand-built.       |
| `flutter_secure_storage` | `services/flutter_secret_store.dart`, `services/settings_store.dart`            | Keychain on iOS, Keystore-backed on Android. Holds the PIN record, the photo key and settings.    | There'd be nowhere safe to keep the PIN record or the photo key.     |
| `cryptography`           | `pin_hasher.dart`, `photo_vault.dart`                                           | PBKDF2 for the PIN, so only a salted hash is stored. AES-256-GCM for ID photos on the phone.      | The PIN check and ID photos would be readable on the phone.          |
| `camera`                 | `services/camera_service.dart`, the document and liveness screens               | The live preview inside the document frame, and the front camera for liveness.                    | No document photos and no liveness check.                            |
| `file_picker`            | `services/file_picker_service.dart`                                             | "Upload a file": JPEG, PNG or PDF, up to 5 MB, checked by `UploadRules`.                          | The camera would be the only way to send a document.                 |
| `permission_handler`     | `services/permission_service.dart`, `CameraPermissionCubit`                     | Asks for the camera. Tells "denied" from "denied for good", so the screen can offer Settings.     | A blocked camera would just fail, with no way to Settings.           |
| `local_auth`             | `services/biometrics_service.dart`                                              | Face ID or fingerprint to unlock. Transfers still need the PIN.                                   | Unlocking would need the PIN every time.                             |
| `wm_ui`                  | `packages/wm_ui`                                                                | Our design system: tokens, theme and components.                                                  | Each screen would pick its own colours, and contrast would drift.    |
| `flutter_lints` (dev)    | `analysis_options.yaml`, app and `wm_ui`                                        | Flutter's recommended lints. CI fails on any issue.                                               | Common mistakes would slip past review and CI.                       |
| `flutter_test` (dev)     | `packages/wm_ui/test`                                                           | Contrast and theme tests.                                                                         | Nothing would prove every colour pair still passes.                  |

The brief allows a fixed list of packages. Where a common one wasn't on
it, I wrote the small part I needed:

| Not used           | What I did instead                                                                   |
| ------------------ | ------------------------------------------------------------------------------------ |
| `equatable`        | Hand-written `==` and `hashCode` on each state.                                      |
| `bloc_concurrency` | My own `sequential`, `droppable` and `restartable` in `core/bloc/transformers.dart`. |
| `path_provider`    | Encrypted photos go in the camera's own private cache folder.                        |
| `device_info_plus` | A platform channel of my own, in Kotlin and Swift (`services/platform_info.dart`).   |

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
