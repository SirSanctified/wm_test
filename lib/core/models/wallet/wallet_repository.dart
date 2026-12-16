import 'dart:convert';

import '../common/offline_exception.dart';
import 'wallet.dart';

abstract interface class WalletRepository {
  /// The latest balance. Throws [OfflineException] when the
  /// service can't be reached.
  Future<Wallet> getWallet();
}

/// Reads the seeded wallet.json, passed in as [loadJson] for the same reason
/// as MockTransactionRepository: the models can't open the app's assets.
class MockWalletRepository implements WalletRepository {
  MockWalletRepository(
    this._loadJson, {
    this.latency = const Duration(milliseconds: 800),
  });

  final Future<String> Function() _loadJson;
  final Duration latency;

  /// The debug menu switches this on to rehearse the error states.
  bool simulateOffline = false;

  /// Spent since the app started, taken off the seeded balance.
  int _spentCents = 0;

  /// Takes [pence] off the balance, as the server would after a transfer.
  /// Only the mock needs this: a real balance comes from the server.
  void recordSpend(int pence) => _spentCents += pence;

  @override
  Future<Wallet> getWallet() async {
    await Future<void>.delayed(latency);
    if (simulateOffline) throw const OfflineException();
    final json = jsonDecode(await _loadJson()) as Map<String, Object?>;
    final seeded = WalletDto.fromJson(json).toDomain();
    return Wallet(
      holderFirstName: seeded.holderFirstName,
      holderLastName: seeded.holderLastName,
      balanceCents: seeded.balanceCents - _spentCents,
      feeCents: seeded.feeCents,
      cardLast4: seeded.cardLast4,
      cardExpiry: seeded.cardExpiry,
    );
  }
}
