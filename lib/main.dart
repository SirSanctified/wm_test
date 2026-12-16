import 'dart:async';
import 'dart:io';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wm_test/core/models/security/pin_repository.dart';

import 'app/app.dart';
import 'core/bloc/settings_cubit.dart';
import 'services/settings_store.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'services/flutter_secret_store.dart';
import '/core/models/kyc/photo_vault.dart';

Future<void> main() async {
  // Plugins such as secure storage talk to the platform, which needs the
  // binding before runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Before any bloc exists, so the observer sees all of them.
  Bloc.observer = const AppBlocObserver();
  _registerFontLicence();

  // One storage instance for the whole app, so every read and write uses
  // the same options.
  const storage = FlutterSecureStorage();
  const secrets = FlutterSecretStore(storage);
  final vault = AesGcmPhotoVault(
    secrets,
    folder: Directory('${Directory.systemTemp.path}/wm_kyc'),
  );

  // Photos left by a KYC flow that never finished (the app was killed, the
  // phone restarted). The privacy rule says abandoned photos are deleted.
  try {
    await vault.deleteAll();
  } on Exception catch (error, stackTrace) {
    developer.log(
      'Start-up photo sweep failed',
      name: 'kyc',
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }

  // Await the saved theme before the first frame: no light-to-dark flash.
  final settings = await SettingsCubit.load(SecureSettingsStore(storage));

  final pins = SecurePinRepository(secrets);
  // First run only. Not awaited: hashing is slow on purpose, and nothing
  // asks for the PIN in the first seconds.
  unawaited(
    PracticePin.ensure(pins).catchError((Object error, StackTrace stack) {
      developer.log(
        'Saving the practice PIN failed',
        name: 'security',
        error: error,
        stackTrace: stack,
        level: 1000,
      );
    }),
  );

  runApp(
    WiremitApp(settings: settings, secrets: secrets, pins: pins, vault: vault),
  );
}

/// Poppins is bundled under the SIL Open Font License, which asks for the
/// licence to travel with the font. This adds it to Flutter's licence page
/// (showLicensePage), next to the packages' licences.
void _registerFontLicence() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(<String>['Poppins'], text);
  });
}
