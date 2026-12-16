import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_test/core/models/card/card_repository.dart';
import 'package:wm_test/core/models/card/wallet_provisioning_service.dart';
import 'package:wm_test/core/models/card/wiremit_card.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../core/ui/snack.dart';
import '../../confirm_pin.dart';
import '../bloc/card_cubit.dart';
import '../wallet_text.dart';
import 'wallet_result_page.dart';
import 'wallet_sheet.dart';

/// The Wmizi card: its picture, its phone-wallet status and the way to add
/// it, freezing, and (later) the card number.
///
/// Opened from Home's card tile, inside the Home tab. CardCubit is
/// app-wide (see app.dart), so this screen only reads and asks it.
class CardPage extends StatefulWidget {
  const CardPage({super.key});

  @override
  State<CardPage> createState() => _CardPageState();
}

class _CardPageState extends State<CardPage> {
  /// Adding, in the order the platforms expect:
  /// 1. Wmizi checks it's really them: the PIN.
  /// 2. The wallet's own sheet: the card, the terms, Agree. Simulated.
  /// 3. The wallet answers, and a result page says what happened.
  Future<void> _add() async {
    final cubit = context.read<CardCubit>();
    final card = cubit.state.card;
    final wallet = cubit.state.wallet;
    if (!cubit.state.canAdd || card == null || wallet == null) return;

    final pin = await confirmPin(
      context,
      title: 'Enter your PIN',
      message: 'We ask for it before your card goes into ${wallet.label}.',
    );
    if (!mounted) return;
    switch (pin) {
      case WmPinAccepted():
        break;
      case WmPinTooManyTries():
        showSnack(context, 'Too many wrong PINs. Your card wasn’t added.');
        return;
      case null:
        return; // Cancelled.
    }

    final agreed = await showSimulatedWalletSheet(
      context,
      card: card,
      wallet: wallet,
    );
    if (!mounted || !agreed) return;

    final result = await cubit.addToWallet();
    if (!mounted || result == null) return;

    final action = await Navigator.of(context, rootNavigator: true).push(
      switch (result) {
        WalletAdded() => CardAddedPage.route(
          card: cubit.state.card ?? card,
          wallet: wallet,
        ),
        WalletAddFailed(:final code) => CardAddFailedPage.route(code),
      },
    );
    if (!mounted) return;

    switch (action) {
      case WalletResultAction.tryAgain:
        await _add();
      case WalletResultAction.done || WalletResultAction.home:
        Navigator.of(context).popUntil((route) => route.isFirst);
      case null:
        break; // Back: stay on the card screen.
    }
  }

  Future<void> _setFrozen(bool frozen) async {
    final ok = await context.read<CardCubit>().setFrozen(frozen);
    if (!mounted) return;
    showSnack(context, switch ((ok, frozen)) {
      (true, true) => 'Card frozen. Payments are paused.',
      (true, false) => 'Card unfrozen. You can pay again.',
      (false, true) => 'We couldn\'t freeze your card. Try again.',
      (false, false) => 'We couldn\'t unfreeze your card. Try again.',
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Wiremit card',
          style: WmType.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [if (kDebugMode) const _DebugMenu()],
      ),
      body: BlocBuilder<CardCubit, CardState>(
        builder: (context, state) => switch (state.load) {
          CardLoad.loading => const _Loading(),
          CardLoad.failed => WmErrorState(
            title: 'We couldn’t load your card',
            message: 'Check your connection and try again.',
            onRetry: () => context.read<CardCubit>().retry(),
          ),
          CardLoad.ready => _Body(
            state: state,
            onAdd: _add,
            onFreeze: _setFrozen,
            onShowNumber: () =>
                showSnack(context, 'Showing the card number isn\'t built yet.'),
          ),
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.state,
    required this.onAdd,
    required this.onFreeze,
    required this.onShowNumber,
  });

  final CardState state;
  final VoidCallback onAdd;
  final ValueChanged<bool> onFreeze;
  final VoidCallback onShowNumber;

  @override
  Widget build(BuildContext context) {
    final card = state.card!;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            WmSize.lg,
            WmSize.xs,
            WmSize.lg,
            WmSize.lg,
          ),
          children: [
            WmCardTile(
              last4: card.last4,
              holderName: card.holderName,
              statusLabel: card.frozen ? 'Frozen' : 'Active',
              frozen: card.frozen,
            ),
            const SizedBox(height: WmSize.md),
            _WalletSection(state: state, onAdd: onAdd),
            const SizedBox(height: WmSize.md),
            _Controls(
              frozen: card.frozen,
              busy: state.freezing,
              onFreeze: onFreeze,
              onShowNumber: onShowNumber,
            ),
          ],
        ),
      ),
    );
  }
}

/// The phone-wallet card: status, and the way to add, as each platform
/// asks.
class _WalletSection extends StatelessWidget {
  const _WalletSection({required this.state, required this.onAdd});

  final CardState state;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final status = state.walletStatus;
    final wallet = state.wallet;
    final card = state.card!;
    final adding = status == WalletStatus.adding;
    final onPressed = state.canAdd ? onAdd : null;

    final body = WmType.body.copyWith(
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      color: tokens.text,
    );
    Widget note(String text, {Color? color}) => Text(
      text,
      style: body.copyWith(color: color, fontWeight: FontWeight.w600),
    );

    final content = <Widget>[
      if (status == WalletStatus.added) ...[
        // Apple's wording once a card is in Wallet: the button goes, and
        // "Added to Apple Wallet" takes its place.
        Row(
          children: [
            Icon(Icons.check_rounded, size: 20, color: tokens.successText),
            const SizedBox(width: WmSize.xs),
            Expanded(
              child: Text(
                wallet == null
                    ? 'Added to your phone wallet'
                    : 'Added to ${wallet.label} on ${wallet.device}',
                style: WmType.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.successText,
                ),
              ),
            ),
          ],
        ),
        if (card.frozen)
          note(
            'Payments from your phone wallet are paused while the card '
            'is frozen.',
          ),
      ] else if (wallet == null)
        // No wallet that takes cards: no button at all, as both platforms
        // ask, just the reason.
        Text(
          'This phone has no wallet that can take cards, so there’s nothing '
          'to add your Wmizi card to.',
          style: body,
        )
      else ...[
        Text(
          'Add your Wmizi card to ${wallet.label} to pay in shops with '
          '${wallet.device}.',
          style: body,
        ),
        if (card.frozen)
          note(
            'Unfreeze your card first: a frozen card can’t be added.',
            color: tokens.errorText,
          ),
        if (status == WalletStatus.failed)
          Semantics(
            liveRegion: true,
            child: note(
              'The last try didn’t work (${state.failureCode}). You can try '
              'again.',
              color: tokens.errorText,
            ),
          ),
        switch (wallet) {
          PhoneWallet.apple => _AppleWalletRow(
            adding: adding,
            onPressed: onPressed,
          ),
          PhoneWallet.google => WmWalletButton(
            state: adding
                ? WmWalletButtonState.adding
                : WmWalletButtonState.ready,
            onPressed: onPressed,
          ),
        },
      ],
    ];

    return WmPanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Phone wallet',
                    style: WmType.body.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              WmStatusPill(label: status.label, tone: status.tone),
            ],
          ),
          ...content,
          Text(
            'Practice app: adding to the wallet is simulated.',
            style: WmType.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// Apple's "row selector": a list row with the Apple Pay mark and "Add to
/// Apple Wallet". Apple asks for this, not the Add to Apple Wallet button,
/// whenever a screen comes before its sheet, and the PIN does. The mark is
/// Apple's artwork, so a real release puts it where the wallet icon is.
class _AppleWalletRow extends StatelessWidget {
  const _AppleWalletRow({required this.adding, required this.onPressed});

  final bool adding;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final enabled = !adding && onPressed != null;
    final ink = enabled || adding ? tokens.text : tokens.disabledText;
    final label = adding ? 'Adding to Apple Wallet…' : 'Add to Apple Wallet';

    return Semantics(
      button: true,
      enabled: enabled,
      liveRegion: adding,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: tokens.background,
        borderRadius: BorderRadius.circular(WmRadius.input),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WmSize.sm,
                vertical: WmSize.xs,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 26,
                    decoration: BoxDecoration(
                      border: Border.all(color: tokens.outline),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 16,
                      color: ink,
                    ),
                  ),
                  const SizedBox(width: WmSize.sm),
                  Expanded(
                    child: Text(
                      label,
                      style: WmType.body.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                  ),
                  if (adding)
                    SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: tokens.primary,
                      ),
                    )
                  else
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: tokens.text,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.frozen,
    required this.busy,
    required this.onFreeze,
    required this.onShowNumber,
  });

  final bool frozen;
  final bool busy;
  final ValueChanged<bool> onFreeze;
  final VoidCallback onShowNumber;

  @override
  Widget build(BuildContext context) {
    return WmRowGroup(
      children: [
        WmSwitchRow(
          label: 'Freeze card',
          subtitle: frozen ? 'Card payments are paused.' : null,
          value: frozen,
          onChanged: busy ? null : onFreeze,
        ),
        WmLinkRow(
          label: 'Show card number',
          value: 'Needs your PIN',
          onTap: onShowNumber,
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        WmSize.lg,
        WmSize.xs,
        WmSize.lg,
        WmSize.lg,
      ),
      children: [
        const WmCardTile.loading(),
        const SizedBox(height: WmSize.md),
        const WmSkeleton.block(height: 150),
        const SizedBox(height: WmSize.md),
        const WmSkeleton.block(height: 110),
      ],
    );
  }
}

enum _Debug { failNextAdd, apple, google, noWallet, freezeOffline }

/// Debug builds with the mocks only: rehearse a failed add, try each
/// platform's flow on one phone, and make freezing fail.
class _DebugMenu extends StatelessWidget {
  const _DebugMenu();

  @override
  Widget build(BuildContext context) {
    final provisioning = context.read<WalletProvisioningService>();
    final cards = context.read<CardRepository>();
    if (provisioning is! MockWalletProvisioningService ||
        cards is! MockCardRepository) {
      return const SizedBox.shrink();
    }

    void say(String message) => showSnack(context, 'Debug: $message');

    void pretend(PhoneWallet? wallet) {
      provisioning.wallet = wallet;
      context.read<CardCubit>().checkWallet();
      say('this phone now has ${wallet?.label ?? 'no wallet'}.');
    }

    return PopupMenuButton<_Debug>(
      tooltip: 'Debug: card and wallet',
      icon: const Icon(Icons.bug_report_outlined),
      onSelected: (choice) {
        switch (choice) {
          case _Debug.failNextAdd:
            provisioning.failNextAdd();
            say('the next add will fail (WAL-502).');
          case _Debug.apple:
            pretend(PhoneWallet.apple);
          case _Debug.google:
            pretend(PhoneWallet.google);
          case _Debug.noWallet:
            pretend(null);
          case _Debug.freezeOffline:
            cards.simulateOffline = !cards.simulateOffline;
            say(
              cards.simulateOffline
                  ? 'freezing will fail until you switch this off.'
                  : 'freezing works again.',
            );
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: _Debug.failNextAdd,
          child: Text('Next add: wallet doesn’t answer (WAL-502)'),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: _Debug.apple,
          child: Text('Pretend wallet: Apple Wallet'),
        ),
        const PopupMenuItem(
          value: _Debug.google,
          child: Text('Pretend wallet: Google Wallet'),
        ),
        const PopupMenuItem(
          value: _Debug.noWallet,
          child: Text('Pretend wallet: none'),
        ),
        const PopupMenuDivider(),
        CheckedPopupMenuItem(
          value: _Debug.freezeOffline,
          checked: cards.simulateOffline,
          child: const Text('Card service offline'),
        ),
      ],
    );
  }
}
