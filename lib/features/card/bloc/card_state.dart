import 'package:flutter/foundation.dart';

import '../../../core/models/card/wiremit_card.dart';

enum CardLoad { loading, ready, failed }

/// Where the card stands with this phone's wallet. Home's tile and the card
/// screen both show it.
enum WalletStatus {
  notAdded,
  adding,
  added,

  /// The last try didn't work. Shown until the next try.
  failed,

  /// This phone has no wallet that takes cards.
  unavailable,
}

@immutable
final class CardState {
  const CardState({
    this.load = CardLoad.loading,
    this.card,
    this.wallet,
    this.adding = false,
    this.failureCode,
    this.freezing = false,
    this.savingControl,
  });

  final CardLoad load;
  final WiremitCard? card;

  /// This phone's wallet, or null if it has none that takes cards.
  final PhoneWallet? wallet;

  /// The wallet is working on it.
  final bool adding;

  /// The last add's error code, like WAL-502, until the next try.
  final String? failureCode;

  /// A freeze or unfreeze is on its way to the server.
  final bool freezing;

  /// The payment switch on its way to the server, if any.
  final CardControl? savingControl;

  WalletStatus get walletStatus {
    if (card?.inWallet ?? false) return WalletStatus.added;
    if (adding) return WalletStatus.adding;
    if (wallet == null) return WalletStatus.unavailable;
    if (failureCode != null) return WalletStatus.failed;
    return WalletStatus.notAdded;
  }

  /// Whether adding can start now. A frozen card can't go into a wallet:
  /// it would be declined at the till anyway.
  bool get canAdd =>
      load == CardLoad.ready &&
      !(card?.frozen ?? true) &&
      (walletStatus == WalletStatus.notAdded ||
          walletStatus == WalletStatus.failed);

  /// [wallet] isn't here: it's set when the state is built (see
  /// CardCubit.start and checkWallet), never copied over by accident.
  CardState copyWith({
    CardLoad? load,
    WiremitCard? card,
    bool? adding,
    String? failureCode,
    bool clearFailure = false,
    bool? freezing,
    CardControl? Function()? savingControl,
  }) {
    return CardState(
      load: load ?? this.load,
      card: card ?? this.card,
      wallet: wallet,
      adding: adding ?? this.adding,
      failureCode: clearFailure ? null : failureCode ?? this.failureCode,
      freezing: freezing ?? this.freezing,
      savingControl: savingControl != null
          ? savingControl()
          : this.savingControl,
    );
  }

  /// The same state with a different wallet, including none.
  CardState withWallet(PhoneWallet? wallet) {
    return CardState(
      load: load,
      card: card,
      wallet: wallet,
      adding: adding,
      failureCode: failureCode,
      freezing: freezing,
      savingControl: savingControl,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CardState &&
      other.load == load &&
      other.card == card &&
      other.wallet == wallet &&
      other.adding == adding &&
      other.failureCode == failureCode &&
      other.freezing == freezing &&
      other.savingControl == savingControl;

  @override
  int get hashCode => Object.hash(
    load,
    card,
    wallet,
    adding,
    failureCode,
    freezing,
    savingControl,
  );

  @override
  String toString() => 'CardState($load, $walletStatus, $card)';
}
