import 'dart:async';

import '../common/offline_exception.dart';
import '../security/secret_store.dart';
import '../wallet/wallet_repository.dart';
import 'wiremit_card.dart';

/// The Wiremit card as the server knows it. Screens watch it; the card
/// screen changes it.
abstract interface class CardRepository {
  /// The card now, then every change. Home's tile and the card screen both
  /// listen, so a change on one shows on the other at once.
  Stream<WiremitCard> watchCard();

  /// Freezes or unfreezes the card. Throws [OfflineException] when the
  /// service can't be reached.
  Future<void> setFrozen(bool frozen);

  /// Records that this phone's wallet now holds the card. Called after the
  /// wallet says yes; a real server would learn it from the card network.
  Future<void> markInWallet();
}

/// Builds the card from wallet.json (its last four digits and the holder's
/// name), and keeps the two switches, frozen and in wallet, in the
/// SecretStore so they survive a restart. The same approach as
/// MockKycRepository and the identity status.
class MockCardRepository implements CardRepository {
  MockCardRepository(
    this._store, {
    required this._wallets,
    this.latency = const Duration(milliseconds: 600),
  });

  final SecretStore _store;
  final WalletRepository _wallets;

  /// How long freezing takes, so the switch's busy state is visible.
  final Duration latency;

  /// The debug menu switches this on to rehearse a failed freeze. It stays
  /// on until switched off.
  bool simulateOffline = false;

  static const String _frozenKey = 'card.frozen';
  static const String _inWalletKey = 'card.in_wallet';

  final StreamController<WiremitCard> _changes =
      StreamController<WiremitCard>.broadcast();

  WiremitCard? _card;

  Future<WiremitCard> _current() async {
    final cached = _card;
    if (cached != null) return cached;
    final wallet = await _wallets.getWallet();
    final card = WiremitCard(
      last4: wallet.cardLast4,
      holderName: '${wallet.holderFirstName} ${wallet.holderLastName}',
      frozen: await _store.read(_frozenKey) == 'true',
      inWallet: await _store.read(_inWalletKey) == 'true',
    );
    return _card = card;
  }

  @override
  Stream<WiremitCard> watchCard() async* {
    // A broadcast stream only delivers later events, so a new listener gets
    // the current card first.
    yield await _current();
    yield* _changes.stream;
  }

  @override
  Future<void> setFrozen(bool frozen) async {
    await Future<void>.delayed(latency);
    if (simulateOffline) throw const OfflineException();
    final card = await _current();
    await _store.write(_frozenKey, '$frozen');
    _save(card.copyWith(frozen: frozen));
  }

  @override
  Future<void> markInWallet() async {
    final card = await _current();
    await _store.write(_inWalletKey, 'true');
    _save(card.copyWith(inWallet: true));
  }

  void _save(WiremitCard card) {
    _card = card;
    _changes.add(card);
  }
}
