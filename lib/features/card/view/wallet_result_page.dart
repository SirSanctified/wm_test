import 'package:material_ui/material_ui.dart';

import 'package:wm_ui/wm_ui.dart';

import '../../../core/models/card/wiremit_card.dart';
import '../../../core/ui/illustration.dart';
import '../wallet_text.dart';

/// What a wallet result page asks the card screen to do. Back pops with
/// null, which leaves the person on the card screen.
enum WalletResultAction { done, tryAgain, home }

/// The card is in the phone's wallet.
class CardAddedPage extends StatelessWidget {
  const CardAddedPage({required this.card, required this.wallet, super.key});

  final WiremitCard card;
  final PhoneWallet wallet;

  static Route<WalletResultAction> route({
    required WiremitCard card,
    required PhoneWallet wallet,
  }) {
    return MaterialPageRoute<WalletResultAction>(
      builder: (_) => CardAddedPage(card: card, wallet: wallet),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WmResultPage(
      tone: WmResultTone.success,
      illustration: const IllustrationImage(Illustration.cardAdded),
      title: 'Your card is in your phone wallet',
      message:
          'You can now pay in shops with your Wiremit card on ${wallet.device}. '
          'Your balance and limits stay the same.',
      details: _AddedDetails(card: card, wallet: wallet),
      primary: (
        label: 'Done',
        onPressed: () => Navigator.of(context).pop(WalletResultAction.done),
      ),
    );
  }
}

class _AddedDetails extends StatelessWidget {
  const _AddedDetails({required this.card, required this.wallet});

  final WiremitCard card;
  final PhoneWallet wallet;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        children: [
          const _SimulatedChip(),
          const SizedBox(height: WmSize.screen),
          WmDetailRows(
            rows: [
              WmDetailRow(
                'Card',
                value: 'Wiremit Visa debit •• ${card.last4}',
                tabular: true,
              ),
              WmDetailRow('Wallet', value: '${wallet.label}, ${wallet.device}'),
              const WmDetailRow(
                'Status',
                trailing: WmStatusPill(
                  label: 'In wallet',
                  tone: WmTone.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The wallet didn't take the card.
class CardAddFailedPage extends StatelessWidget {
  const CardAddFailedPage({required this.code, super.key});

  /// Like WAL-502.
  final String code;

  static Route<WalletResultAction> route(String code) {
    return MaterialPageRoute<WalletResultAction>(
      builder: (_) => CardAddFailedPage(code: code),
    );
  }

  @override
  Widget build(BuildContext context) {
    void pop(WalletResultAction action) => Navigator.of(context).pop(action);

    return WmResultPage(
      tone: WmResultTone.failure,
      illustration: const IllustrationImage(Illustration.cardFailed),
      title: 'We couldn’t add your card',
      message:
          'Your phone wallet didn’t answer, so nothing changed. Your card '
          'still works in the Wiremit app.',
      details: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: WmTipList(
          tips: const [
            WmTip(
              'Check your connection',
              icon: Icons.sync_rounded,
              detail: 'This step needs the internet.',
            ),
            WmTip(
              'Open your wallet app once',
              icon: Icons.account_balance_wallet_outlined,
              detail: 'It may need you to sign in first.',
            ),
          ],
          footnote: 'Error $code · Simulated in this practice app',
        ),
      ),
      primary: (
        label: 'Try again',
        onPressed: () => pop(WalletResultAction.tryAgain),
      ),
      secondary: (
        label: 'Back to home',
        onPressed: () => pop(WalletResultAction.home),
      ),
    );
  }
}

class _SimulatedChip extends StatelessWidget {
  const _SimulatedChip();

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(WmRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: WmSize.sm, vertical: 5),
        child: Text(
          'Simulated in this practice app',
          style: WmType.caption.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
