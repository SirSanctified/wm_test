import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/settings_store.dart';

/// App-wide settings. Only the theme for now; hide balance, biometric unlock
/// and auto-lock join it later, each as one more field.
@immutable
class SettingsState {
  /// Follows the phone's light or dark setting until the person picks one.
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.hideBalance = true,
    this.biometricUnlock = false,
  });

  /// System, Light or Dark, from Profile.
  final ThemeMode themeMode;

  /// Home shows the balance as dots. On until the person taps the eye.
  final bool hideBalance;

  /// Unlock with Face ID or a fingerprint instead of the PIN. Sending
  /// money still asks for the PIN.
  final bool biometricUnlock;

  /// A copy with the given fields changed.
  SettingsState copyWith({
    ThemeMode? themeMode,
    bool? hideBalance,
    bool? biometricUnlock,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      hideBalance: hideBalance ?? this.hideBalance,
      biometricUnlock: biometricUnlock ?? this.biometricUnlock,
    );
  }

  // Written by hand because equatable isn't on the allowed package list.
  // Bloc skips emitting a state equal to the current one, so this matters.
  @override
  bool operator ==(Object other) =>
      other is SettingsState &&
      other.themeMode == themeMode &&
      other.hideBalance == hideBalance &&
      other.biometricUnlock == biometricUnlock;

  @override
  int get hashCode => Object.hash(themeMode, hideBalance, biometricUnlock);
}

/// Holds the settings, applies changes at once and saves them.
///
/// A Cubit rather than a Bloc: changes are plain method calls with no event
/// timing to manage (no debounce, no dropping), so events would add nothing.
class SettingsCubit extends Cubit<SettingsState> {
  /// Use [load] in the app. This constructor is for tests that need a
  /// specific starting state.
  SettingsCubit(this._store, super.initialState);

  final SettingsStore _store;

  /// Reads the saved settings before the first frame, so someone who chose
  /// Dark never sees a flash of the light theme on launch.
  static Future<SettingsCubit> load(SettingsStore store) async {
    final (themeMode, hideBalance, biometricUnlock) = await (
      store.readThemeMode(),
      store.readHideBalance(),
      store.readBiometricUnlock(),
    ).wait;

    return SettingsCubit(
      store,
      SettingsState(
        themeMode: themeMode ?? ThemeMode.system,
        // Hidden until the person shows it, so a glance over a shoulder
        // on first launch gives nothing away. Their choice is saved.
        hideBalance: hideBalance ?? true,
        biometricUnlock: biometricUnlock ?? false,
      ),
    );
  }

  /// Switches the theme straight away, then saves the choice. If saving
  /// fails, the new theme still holds until the app closes.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == state.themeMode) return;
    emit(state.copyWith(themeMode: mode));
    try {
      await _store.writeThemeMode(mode);
    } on Exception catch (error, stackTrace) {
      // Reported to BlocObserver for logging; not shown to the person,
      // because the theme they picked is already on screen.
      addError(error, stackTrace);
    }
  }

  /// Applies at once and is saved; Profile checks the PIN and the
  /// biometric itself before turning it on.
  Future<void> setBiometricUnlock(bool on) async {
    if (on == state.biometricUnlock) return;
    emit(state.copyWith(biometricUnlock: on));
    try {
      await _store.writeBiometricUnlock(on);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  /// Toggles the [hideBalance] to the new state and saves the new state
  Future<void> toggleHideBalance() async {
    emit(state.copyWith(hideBalance: !state.hideBalance));
    try {
      await _store.writeHideBalance(state.hideBalance);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }
}
