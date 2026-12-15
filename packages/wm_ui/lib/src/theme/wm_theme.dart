import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'wm_metrics.dart';
import 'wm_tokens.dart';
import 'wm_type.dart';

/// Builds the app's [ThemeData] for each brightness from [WmTokens].
///
/// ```dart
/// MaterialApp(
///   theme: WmTheme.light(),
///   darkTheme: WmTheme.dark(),
///   themeMode: themeMode, // System, Light or Dark, from SettingsCubit
/// )
/// ```
///
/// Two jobs happen here:
///
/// 1. The tokens are translated into a [ColorScheme], so Material's own
///    widgets (dialogs, checkboxes, date pickers, text selection) use the
///    palette without per-screen styling.
/// 2. Component themes set the shapes, sizes and states from the brief, for
///    the Material widgets the app uses.
abstract final class WmTheme {
  /// The light theme. Pass [platform] only in tests.
  static ThemeData light({TargetPlatform? platform}) =>
      _build(WmTokens.light, WmTokens.dark, Brightness.light, platform);

  /// The dark theme. Pass [platform] only in tests.
  static ThemeData dark({TargetPlatform? platform}) =>
      _build(WmTokens.dark, WmTokens.light, Brightness.dark, platform);

  static ThemeData _build(
    WmTokens t,
    WmTokens opposite,
    Brightness brightness,
    TargetPlatform? platform,
  ) {
    final TargetPlatform resolvedPlatform = platform ?? defaultTargetPlatform;
    final bool isApple =
        resolvedPlatform == TargetPlatform.iOS ||
        resolvedPlatform == TargetPlatform.macOS;

    return ThemeData(
      colorScheme: _colorScheme(t, opposite, brightness),
      platform: platform,
      // Poppins, declared in the app's pubspec, so the few Material styles
      // outside the TextTheme also get it.
      fontFamily: WmType.fontFamily,
      textTheme: WmType.textTheme(t),
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      dividerColor: t.line,
      // 48 x 48 touch targets: Material pads small controls (checkboxes,
      // chips, icon buttons) out to 48 dp of tappable area.
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      // On iPhone a press shows a highlight, not Android's ripple. Null keeps
      // Flutter's default everywhere else.
      splashFactory: isApple ? NoSplash.splashFactory : null,
      // The tokens ride along inside ThemeData, so WmTokens.of(context)
      // works anywhere below MaterialApp.
      extensions: <ThemeExtension<dynamic>>[t],
      iconTheme: _icons(t),
      appBarTheme: _appBar(t, brightness),
      navigationBarTheme: _navigationBar(t),
      navigationRailTheme: _navigationRail(t),
      filledButtonTheme: FilledButtonThemeData(style: _filledButton(t)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: _outlinedButton(t)),
      textButtonTheme: TextButtonThemeData(style: _textButton(t)),
      inputDecorationTheme: _inputDecoration(t),
      chipTheme: _chip(t),
      switchTheme: _switch(t),
      cardTheme: CardThemeData(
        color: t.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(WmRadius.card)),
          side: BorderSide(color: t.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: WmType.heading.copyWith(color: t.text),
        contentTextStyle: WmType.body.copyWith(color: t.text),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WmRadius.card)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        modalBackgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: t.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(WmRadius.card),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.text,
        contentTextStyle: WmType.body.copyWith(color: t.onText),
        // The bar is ink-coloured, so its action uses the other theme's
        // text-green: the one that reads on ink (8.66:1 light, 5.93:1 dark).
        actionTextColor: opposite.primaryText,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WmRadius.card)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        // The spinner is a thin mark on a surface, so it takes the
        // text-green; the bright green would be 2.1:1 on white.
        color: t.primaryText,
        linearTrackColor: t.primaryTint,
        // The circle behind the pull-to-refresh spinner.
        refreshBackgroundColor: t.surface,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.primaryText,
        // A wash of brand green behind selected text; the text keeps its
        // own colour on top.
        selectionColor: t.primary.withValues(alpha: 0.32),
        selectionHandleColor: t.primaryText,
      ),
    );
  }

  /// Maps the palette's roles onto Material's.
  ///
  /// Built role by role instead of with ColorScheme.fromSeed: fromSeed
  /// generates its own tones from one colour, so Wiremit's exact green, and
  /// the contrast measured for it, wouldn't survive.
  static ColorScheme _colorScheme(
    WmTokens t,
    WmTokens opposite,
    Brightness brightness,
  ) {
    return ColorScheme(
      brightness: brightness,
      // The one mapping that isn't obvious. Material paints `primary` as
      // thin marks and text on surfaces: radio dots, checkboxes, the cursor,
      // tab labels, a selected date. The brand green is 2.1:1 on white, so
      // those get the text-green. The brand green goes where Material wants
      // a large fill with text on top, which is the container role, and the
      // button themes below use it directly.
      primary: t.primaryText,
      onPrimary: t.onPrimaryText,
      primaryContainer: t.primary,
      onPrimaryContainer: t.onPrimary,
      // Material uses the secondary container for selected states: the tab
      // indicator, filter chips, segmented buttons. Those are Jagged Ice.
      // Secondary itself is the ink, Wiremit's second colour.
      secondary: t.text,
      onSecondary: t.onText,
      secondaryContainer: t.primaryTint,
      onSecondaryContainer: t.onPrimaryTint,
      // Tertiary is Material's contrasting accent. Wiremit has no third
      // accent, so it takes the brand surface.
      tertiary: t.brand,
      onTertiary: t.onBrand,
      tertiaryContainer: t.primaryTint,
      onTertiaryContainer: t.onPrimaryTint,
      error: t.error,
      onError: t.onError,
      errorContainer: t.errorTint,
      onErrorContainer: t.errorText,
      // Naming trap: Material's "surface" is the screen itself, which the
      // tokens call background. The tokens' "surface" is a card, which
      // Material calls a surface container.
      surface: t.background,
      onSurface: t.text,
      onSurfaceVariant: t.textSecondary,
      // Cards, sheets, dialogs and the tab bar read these four.
      surfaceContainerLowest: t.surface,
      surfaceContainerLow: t.surface,
      surfaceContainer: t.surface,
      surfaceContainerHigh: t.surface,
      // Filled fields and the off switch track read this one.
      surfaceContainerHighest: t.surfaceMuted,
      outline: t.outline,
      outlineVariant: t.line,
      inverseSurface: t.text,
      onInverseSurface: t.onText,
      inversePrimary: opposite.primaryText,
      shadow: Colors.black,
      scrim: Colors.black,
      // No coloured tint on raised surfaces. Layers are separated with
      // surface and line instead.
      surfaceTint: Colors.transparent,
    );
  }

  /// Outlined icons at 24 px.
  ///
  /// The brief's 1.5 px stroke is finer than Material Icons, which are drawn
  /// with 2 dp strokes. `weight` and `fill` only reach variable icon fonts
  /// such as Material Symbols Outlined: weight 300 is lighter than its
  /// default 400. Check the result against the 1.5 px spec, or use SVG icons
  /// drawn at [WmSize.iconStroke].
  static IconThemeData _icons(WmTokens t) {
    return IconThemeData(
      size: WmSize.icon,
      color: t.text,
      fill: 0,
      weight: 300,
      opticalSize: WmSize.icon,
    );
  }

  static AppBarThemeData _appBar(WmTokens t, Brightness brightness) {
    return AppBarThemeData(
      backgroundColor: t.background,
      foregroundColor: t.text,
      elevation: 0,
      // Stays flat when content scrolls under it.
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      // The brief sets app bar titles in Heading.
      titleTextStyle: WmType.heading.copyWith(color: t.text),
      iconTheme: IconThemeData(size: WmSize.icon, color: t.text),
      systemOverlayStyle: _systemBars(t, brightness),
    );
  }

  /// Status bar and navigation bar icons that read on the background.
  ///
  /// An AppBar applies this for you. A screen without one, such as the
  /// camera, wraps its body in
  /// `AnnotatedRegion<SystemUiOverlayStyle>(value: Theme.of(context).appBarTheme.systemOverlayStyle!, ...)`.
  static SystemUiOverlayStyle _systemBars(WmTokens t, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    // Careful: SystemUiOverlayStyle.dark means dark icons, for a light
    // background, and .light means light icons.
    final SystemUiOverlayStyle base = isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return base.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: t.background,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );
  }

  static NavigationBarThemeData _navigationBar(WmTokens t) {
    return NavigationBarThemeData(
      backgroundColor: t.surface,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      indicatorColor: t.primaryTint,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        final bool selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: WmSize.icon,
          color: selected ? t.onPrimaryTint : t.textSecondary,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        final bool selected = states.contains(WidgetState.selected);
        // The selected tab changes weight and gains the indicator, so it
        // doesn't rely on colour alone.
        return WmType.caption.copyWith(
          color: selected ? t.text : t.textSecondary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        );
      }),
    );
  }

  static NavigationRailThemeData _navigationRail(WmTokens t) {
    return NavigationRailThemeData(
      backgroundColor: t.surface,
      elevation: 0,
      useIndicator: true,
      indicatorColor: t.primaryTint,
      indicatorShape: const StadiumBorder(),
      selectedIconTheme: IconThemeData(
        size: WmSize.icon,
        color: t.onPrimaryTint,
      ),
      unselectedIconTheme: IconThemeData(
        size: WmSize.icon,
        color: t.textSecondary,
      ),
      selectedLabelTextStyle: WmType.caption.copyWith(
        color: t.text,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: WmType.caption.copyWith(color: t.textSecondary),
    );
  }

  // Buttons and chips are pills.
  static const WidgetStatePropertyAll<OutlinedBorder> _pill =
      WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder());

  // A minimum, never a fixed height, so buttons grow with 200% text instead
  // of clipping their labels.
  static const WidgetStatePropertyAll<Size> _buttonMinSize =
      WidgetStatePropertyAll<Size>(Size(WmSize.touchTarget, WmSize.button));

  // 16 + 20 (one line of Button text) + 16 = the 52 dp button.
  static const WidgetStatePropertyAll<EdgeInsetsGeometry> _buttonPadding =
      WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: WmSize.lg, vertical: WmSize.md),
      );

  /// The main action: "Continue", "Send money". A filled pill in Wiremit's
  /// green with a Daintree label.
  static ButtonStyle _filledButton(WmTokens t) {
    return ButtonStyle(
      textStyle: const WidgetStatePropertyAll<TextStyle>(WmType.button),
      minimumSize: _buttonMinSize,
      padding: _buttonPadding,
      shape: _pill,
      elevation: const WidgetStatePropertyAll<double>(0),
      backgroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.disabled)) return t.disabledFill;
        if (states.contains(WidgetState.pressed)) return t.primaryPressed;
        return t.primary;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        return states.contains(WidgetState.disabled)
            ? t.disabledText
            : t.onPrimary;
      }),
      overlayColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        // The pressed fill already shows the press; no extra ink on top.
        if (states.contains(WidgetState.pressed)) return Colors.transparent;
        if (states.contains(WidgetState.focused) ||
            states.contains(WidgetState.hovered)) {
          return t.onPrimary.withValues(alpha: 0.08);
        }
        return null;
      }),
      // Keyboard and switch-access focus: a 2 dp Daintree ring inside the
      // pill, 7.46:1 against the green in both themes. A light ring would
      // vanish on the green in dark mode.
      side: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.focused) &&
            !states.contains(WidgetState.disabled)) {
          return BorderSide(color: t.onPrimary, width: WmSize.borderFocused);
        }
        return null;
      }),
    );
  }

  /// The second action: "Add recipient". An outline pill in the ink colour.
  static ButtonStyle _outlinedButton(WmTokens t) {
    return ButtonStyle(
      textStyle: const WidgetStatePropertyAll<TextStyle>(WmType.button),
      minimumSize: _buttonMinSize,
      padding: _buttonPadding,
      shape: _pill,
      backgroundColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      foregroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        return states.contains(WidgetState.disabled) ? t.disabledText : t.text;
      }),
      side: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.disabled)) {
          return BorderSide(color: t.line, width: WmSize.border);
        }
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: t.primaryText, width: WmSize.borderFocused);
        }
        return BorderSide(color: t.text, width: WmSize.border);
      }),
      overlayColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.pressed)) {
          return t.text.withValues(alpha: 0.08);
        }
        if (states.contains(WidgetState.hovered)) {
          return t.text.withValues(alpha: 0.04);
        }
        return null;
      }),
    );
  }

  /// Quiet actions: "Get help", "Resend code". Text-green, with a 48 dp
  /// touch target.
  static ButtonStyle _textButton(WmTokens t) {
    return ButtonStyle(
      textStyle: const WidgetStatePropertyAll<TextStyle>(WmType.button),
      minimumSize: const WidgetStatePropertyAll<Size>(
        Size(WmSize.touchTarget, WmSize.touchTarget),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: WmSize.md),
      ),
      shape: _pill,
      foregroundColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        return states.contains(WidgetState.disabled)
            ? t.disabledText
            : t.primaryText;
      }),
      overlayColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.pressed)) {
          return t.primaryText.withValues(alpha: 0.12);
        }
        if (states.contains(WidgetState.focused) ||
            states.contains(WidgetState.hovered)) {
          return t.primaryText.withValues(alpha: 0.08);
        }
        return null;
      }),
    );
  }

  /// The field itself. The brief puts the label above the field and the
  /// error below it: the error is Material's errorText, already below, but
  /// a label above is a layout, not a style, so the field component draws
  /// it as a Text over the TextField rather than using labelText.
  static InputDecorationThemeData _inputDecoration(WmTokens t) {
    OutlineInputBorder border(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(WmRadius.input)),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecorationThemeData(
      filled: true,
      fillColor: t.surface,
      // 12 + 22 (one line of Body) + 12 is 46, so the constraint lifts the
      // field to the 48 dp touch target. Both are minimums: the field grows
      // with larger text.
      contentPadding: const EdgeInsets.symmetric(
        horizontal: WmSize.md,
        vertical: WmSize.sm,
      ),
      constraints: const BoxConstraints(minHeight: WmSize.touchTarget),
      hintStyle: WmType.body.copyWith(color: t.textSecondary),
      labelStyle: WmType.caption.copyWith(color: t.textSecondary),
      floatingLabelStyle: WmType.caption.copyWith(color: t.primaryText),
      helperStyle: WmType.caption.copyWith(color: t.textSecondary),
      errorStyle: WmType.caption.copyWith(
        color: t.errorText,
        fontWeight: FontWeight.w500,
      ),
      // Helper and error text wrap at large text sizes instead of being cut.
      helperMaxLines: 3,
      errorMaxLines: 3,
      prefixIconColor: t.textSecondary,
      suffixIconColor: t.textSecondary,
      // outline, not line: an empty field has no text to show where it is,
      // so its edge needs 3:1 against the screen (WCAG 1.4.11).
      border: border(t.outline, WmSize.border),
      enabledBorder: border(t.outline, WmSize.border),
      focusedBorder: border(t.primaryText, WmSize.borderFocused),
      errorBorder: border(t.error, WmSize.borderFocused),
      focusedErrorBorder: border(t.error, WmSize.borderFocused),
      disabledBorder: border(t.line, WmSize.border),
    );
  }

  /// Material's filter and choice chips: pills, Jagged Ice when selected.
  /// Status chips are a component of their own, coloured by [WmTone].
  static ChipThemeData _chip(WmTokens t) {
    return ChipThemeData(
      backgroundColor: t.surface,
      selectedColor: t.primaryTint,
      disabledColor: t.disabledFill,
      checkmarkColor: t.onPrimaryTint,
      labelStyle: WmType.caption.copyWith(
        color: t.text,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: WmType.caption.copyWith(
        color: t.onPrimaryTint,
        fontWeight: FontWeight.w500,
      ),
      side: BorderSide(color: t.outline),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: WmSize.xs),
    );
  }

  /// Material's switch, used on Android. On the switch that is on, the
  /// Daintree thumb on the green track shows the state (7.46:1).
  static SwitchThemeData _switch(WmTokens t) {
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.disabled)) return t.disabledText;
        // Off: a muted thumb with 3:1 against the pale track, so the state
        // is visible. A white thumb there would be 1.6:1.
        return states.contains(WidgetState.selected)
            ? t.onPrimary
            : t.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.disabled)) return t.disabledFill;
        return states.contains(WidgetState.selected) ? t.primary : t.switchOff;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        // The pale off track can't show its own edge, so it gets one.
        return states.contains(WidgetState.disabled) ? t.line : t.outline;
      }),
    );
  }
}
