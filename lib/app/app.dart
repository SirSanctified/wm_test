import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wm_ui/wm_ui.dart';

import '../core/bloc/settings_cubit.dart';
import '../app/tab_shell.dart';

/// The root widget, and the composition root: the one place that decides
/// which implementation each interface gets. Swap a mock for a real API
/// client here, and nothing else changes.
///
/// Order matters: repositories first, then the app-wide blocs built from
/// them, then MaterialApp, so every route can reach all of them.
class WiremitApp extends StatelessWidget {
  /// Everything here is created in main: [settings] must be loaded before
  /// the first frame, and the others share one secure store.
  const WiremitApp({super.key, required this.settings});

  final SettingsCubit settings;
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [BlocProvider<SettingsCubit>.value(value: settings)],
      child: BlocSelector<SettingsCubit, SettingsState, ThemeMode>(
        selector: (state) => state.themeMode,
        builder: (context, themeMode) {
          return MaterialApp(
            title: 'Wiremit',
            debugShowCheckedModeBanner: false,
            theme: WmTheme.light(),
            darkTheme: WmTheme.dark(),
            themeMode: themeMode,
            home: const TabShell(),
          );
        },
      ),
    );
  }
}
