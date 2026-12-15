import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app/app.dart';
import 'core/bloc/settings_cubit.dart';
import 'services/settings_store.dart';

Future<void> main() async {
  // Plugins such as secure storage talk to the platform, which needs the
  // binding before runApp.
  WidgetsFlutterBinding.ensureInitialized();

  _registerFontLicence();

  // One storage instance for the whole app, so every read and write uses
  // the same options.
  const storage = FlutterSecureStorage();

  // Await the saved theme before the first frame: no light-to-dark flash.
  final settings = await SettingsCubit.load(SecureSettingsStore(storage));

  runApp(WiremitApp(settings: settings));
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
