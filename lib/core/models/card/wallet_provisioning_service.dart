import 'wiremit_card.dart';

/// The phone's own wallet: Apple Wallet on an iPhone, Google Wallet on
/// Android.
///
/// The real thing needs issuer approval and the platforms' SDKs (Apple's
/// PassKit in-app provisioning, Google's Push Provisioning API), so this
/// app only has the mock. A real version would sit in the app, behind this
/// same interface, because it needs the platform.
abstract interface class WalletProvisioningService {
  /// This phone's wallet, or null if it has none that takes cards.
  Future<PhoneWallet?> availableWallet();

  /// Asks the wallet to add [card]. Only call it when [availableWallet]
  /// gave a wallet.
  Future<WalletAddResult> addCard(WiremitCard card);
}

/// A pretend wallet that says yes after a pause, unless told to fail.
class MockWalletProvisioningService implements WalletProvisioningService {
  MockWalletProvisioningService({
    required this.wallet,
    this.latency = const Duration(milliseconds: 1500),
  });

  /// The wallet this phone has. The app passes Apple on iOS, Google
  /// on Android and null elsewhere, so a desktop run shows "not available".
  /// The debug menu can change it, to try each platform's flow on one phone.
  PhoneWallet? wallet;

  /// How long the wallet takes to answer, so "Adding to wallet…" shows.
  final Duration latency;

  /// The debug menu can switch this on: every add then fails until it's
  /// switched off.
  bool simulateOffline = false;

  bool _failNext = false;

  /// Makes the next add fail, once. For the debug menu, so Try again works.
  void failNextAdd() => _failNext = true;

  @override
  Future<PhoneWallet?> availableWallet() async => wallet;

  @override
  Future<WalletAddResult> addCard(WiremitCard card) async {
    if (wallet == null) {
      // A programming mistake, not an outcome: callers check first.
      throw StateError('No phone wallet to add the card to');
    }
    await Future<void>.delayed(latency);

    final fail = _failNext || simulateOffline;
    _failNext = false;
    if (fail) return const WalletAddFailed(WalletAddFailed.noAnswer);
    return const WalletAdded();
  }
}
