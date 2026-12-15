import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sees every state change and error in every cubit and bloc. Registered
/// once in main, before runApp.
///
/// Logs go to DevTools' Logging tab under "bloc". States and events are
/// printed with toString, so none of them may carry a secret: see
/// UnlockRequested.toString for how a PIN is kept out.
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    if (kDebugMode) {
      developer.log(
        '${bloc.runtimeType}: ${change.currentState} → ${change.nextState}',
        name: 'bloc',
      );
    }
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    // A real app would also send this to a crash reporter.
    developer.log(
      '${bloc.runtimeType} failed',
      name: 'bloc',
      error: error,
      stackTrace: stackTrace,
      level: 1000, // shown as SEVERE
    );
    super.onError(bloc, error, stackTrace);
  }
}
