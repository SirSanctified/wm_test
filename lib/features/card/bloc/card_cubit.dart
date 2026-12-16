import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/card/card_repository.dart';
import '../../../core/models/card/wallet_provisioning_service.dart';
import '../../../core/models/card/wiremit_card.dart';

import 'card_state.dart';

export 'card_state.dart';

/// The Wiremit Visa card for the whole app: Home's tile and the card screen.
///
/// App-wide, like IdentityCubit, so adding keeps going if the person leaves
/// the card screen, and Home shows "Adding…" meanwhile. The SMS code and
/// the wallet's own sheet come before addToWallet, on the card screen: they're
/// conversations with the person, not state.
class CardCubit extends Cubit<CardState> {
  CardCubit({required this._cards, required this._wallets})
    : super(const CardState());

  final CardRepository _cards;
  final WalletProvisioningService _wallets;
  StreamSubscription<WiremitCard>? _subscription;

  /// Called once when the cubit is created (see app.dart), and by [retry].
  Future<void> start() async {
    if (_subscription != null) return;
    emit(CardState(wallet: state.wallet));

    final wallet = await _availableWallet();
    if (isClosed) return;
    emit(state.withWallet(wallet));

    _subscription = _cards.watchCard().listen(
      (card) => emit(state.copyWith(load: CardLoad.ready, card: card)),
      onError: (Object error, StackTrace stackTrace) {
        addError(error, stackTrace);
        emit(state.copyWith(load: CardLoad.failed));
      },
    );
  }

  /// After a failed load: listen again from the start.
  Future<void> retry() async {
    await _subscription?.cancel();
    _subscription = null;
    await start();
  }

  /// Asks the phone again which wallet it has. The debug menu calls it after
  /// changing the pretend wallet; a real app could call it on resume, in
  /// case the person set up a wallet in the meantime.
  Future<void> checkWallet() async {
    final wallet = await _availableWallet();
    if (!isClosed) emit(state.withWallet(wallet).copyWith(clearFailure: true));
  }

  Future<PhoneWallet?> _availableWallet() async {
    try {
      return await _wallets.availableWallet();
    } on Exception catch (error, stackTrace) {
      // Treated as no wallet: the button hides, nothing breaks.
      addError(error, stackTrace);
      return null;
    }
  }

  /// Asks the wallet to add the card. Returns null when adding can't start
  /// (see CardState.canAdd), otherwise the wallet's answer.
  ///
  /// The caller has already checked the SMS code and shown the wallet's
  /// sheet.
  Future<WalletAddResult?> addToWallet() async {
    final card = state.card;
    if (!state.canAdd || card == null) return null;

    emit(state.copyWith(adding: true, clearFailure: true));
    try {
      final result = await _wallets.addCard(card);
      switch (result) {
        case WalletAdded():
          // Shown at once; the repository's stream then says the same, and
          // Cubit skips the equal state.
          if (!isClosed) {
            emit(state.copyWith(card: card.copyWith(inWallet: true)));
          }
          await _cards.markInWallet();
        case WalletAddFailed(:final code):
          if (!isClosed) emit(state.copyWith(failureCode: code));
      }
      return result;
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      const result = WalletAddFailed(WalletAddFailed.noAnswer);
      if (!isClosed) emit(state.copyWith(failureCode: result.code));
      return result;
    } finally {
      if (!isClosed) emit(state.copyWith(adding: false));
    }
  }

  /// Freezes or unfreezes the card. The switch moves at once and moves back
  /// if the server says no. Returns whether it worked.
  Future<bool> setFrozen(bool frozen) async {
    final card = state.card;
    if (card == null || state.freezing || card.frozen == frozen) return true;

    emit(state.copyWith(freezing: true, card: card.copyWith(frozen: frozen)));
    try {
      await _cards.setFrozen(frozen);
      return true;
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(state.copyWith(card: card)); // put it back
      return false;
    } finally {
      if (!isClosed) emit(state.copyWith(freezing: false));
    }
  }

  /// Switches contactless or online payments on or off. Like [setFrozen],
  /// the switch moves at once and moves back if the server says no.
  /// Returns whether it worked.
  Future<bool> setControl(CardControl control, bool on) async {
    final card = state.card;
    if (card == null || state.savingControl != null) return false;
    if (card.allows(control) == on) return true;

    emit(
      state.copyWith(
        savingControl: () => control,
        card: card.withControl(control, on),
      ),
    );
    try {
      await _cards.setControl(control, on);
      return true;
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(state.copyWith(card: card)); // put it back
      return false;
    } finally {
      if (!isClosed) emit(state.copyWith(savingControl: () => null));
    }
  }

  /// The full number and CVV, or null if they couldn't be fetched. Handed
  /// straight to the caller and never emitted: every state is logged. The
  /// caller asks for the PIN first.
  Future<CardDetails?> getDetails() async {
    try {
      return await _cards.getDetails();
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      return null;
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
