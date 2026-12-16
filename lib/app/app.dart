import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:wm_ui/wm_ui.dart';

import '../core/bloc/settings_cubit.dart';
import '../core/models/card/card_repository.dart';
import '../core/models/activity/transaction_repository.dart';
import '../core/models/kyc/kyc_repository.dart';
import '../core/models/kyc/photo_vault.dart';
import '../core/models/security/otp_repository.dart';
import '../core/models/security/pin_repository.dart';
import '../core/models/security/secret_store.dart';
import '../core/models/card/wallet_provisioning_service.dart';
import '../core/models/card/wiremit_card.dart';
import '../core/models/wallet/wallet_repository.dart';
import '../services/camera_service.dart';
import '../services/file_picker_service.dart';
import '../services/permission_service.dart';
import '../services/biometrics_service.dart';
import '../services/platform_info.dart';
import '../features/card/bloc/card_cubit.dart';
import '../features/kyc/bloc/identity_cubit.dart';
import 'tab_shell.dart';

/// The root widget, and the composition root: the one place that decides
/// which implementation each interface gets. Swap a mock for a real API
/// client here, and nothing else changes.
///
/// Order matters: repositories first, then the app-wide blocs built from
/// them, then MaterialApp, so every route can reach all of them.
class WiremitApp extends StatelessWidget {
  /// Everything here is created in main: [settings] must be loaded before
  /// the first frame, and the others share one secure store.
  const WiremitApp({
    super.key,
    required this.settings,
    required this.secrets,
    required this.pins,
    required this.vault,
  });

  final SettingsCubit settings;
  final SecretStore secrets;
  final PinRepository pins;
  final PhotoVault vault;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        // .value: main created these, so the providers share them but
        // don't own them.
        RepositoryProvider<PinRepository>.value(value: pins),
        RepositoryProvider<PhotoVault>.value(value: vault),
        // SMS codes: 123456 verifies, 000000 has expired, others are wrong.
        RepositoryProvider<OtpRepository>(
          create: (_) => const MockOtpRepository(),
        ),
        RepositoryProvider<PermissionService>(
          create: (_) => const PermissionHandlerService(),
        ),
        RepositoryProvider<CameraService>(
          create: (_) => const PluginCameraService(),
        ),

        RepositoryProvider<FilePickService>(
          create: (_) => const PluginFilePickService(),
        ),
        RepositoryProvider<KycRepository>(
          create: (_) => MockKycRepository(secrets),
        ),
        RepositoryProvider<WalletRepository>(
          create: (_) => MockWalletRepository(
            () =>
                rootBundle.loadString('assets/mock/wallet.json', cache: false),
          ),
        ),
        RepositoryProvider<TransactionRepository>(
          create: (_) => MockTransactionRepository(
            () => rootBundle.loadString(
              'assets/mock/transactions.json',
              cache: false,
            ),
          ),
        ),
        RepositoryProvider<CardRepository>(
          create: (context) => MockCardRepository(
            secrets,
            wallets: context.read<WalletRepository>(),
          ),
        ),
        RepositoryProvider<WalletProvisioningService>(
          // The pretend phone has the wallet its platform would have.
          create: (_) => MockWalletProvisioningService(
            wallet: switch (defaultTargetPlatform) {
              TargetPlatform.iOS => PhoneWallet.apple,
              TargetPlatform.android => PhoneWallet.google,
              _ => null,
            },
          ),
        ),
        RepositoryProvider<BiometricService>(
          create: (_) => LocalAuthBiometricService(),
        ),
        RepositoryProvider<PlatformInfo>(
          create: (_) => const ChannelPlatformInfo(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<IdentityCubit>(
            create: (context) =>
                IdentityCubit(context.read<KycRepository>())..start(),
          ),
          BlocProvider<CardCubit>(
            create: (context) => CardCubit(
              cards: context.read<CardRepository>(),
              wallets: context.read<WalletProvisioningService>(),
            )..start(),
          ),
        ],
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
      ),
    );
  }
}
