import 'package:material_ui/material_ui.dart';
import 'package:wm_test/core/models/card/wiremit_card.dart';
import 'package:wm_ui/wm_ui.dart';

import '../wallet_text.dart';

/// Stands in for the wallet's own sheet. On a real phone the platform draws
/// it (Apple's PKAddPaymentPassViewController, or Google Wallet's add-card
/// sheet) and the app can't change it. This one shows what those show: the
/// card, which wallet it's going into, and the issuer's terms to accept.
///
/// Returns true when the person agreed.
Future<bool> showSimulatedWalletSheet(
  BuildContext context, {
  required WiremitCard card,
  required PhoneWallet wallet,
}) async {
  final agreed = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    // Android sheets have a handle; Apple's has a Cancel button instead.
    showDragHandle: wallet == PhoneWallet.google,
    builder: (_) => SimulatedWalletSheet(card: card, wallet: wallet),
  );
  return agreed ?? false;
}

class SimulatedWalletSheet extends StatelessWidget {
  const SimulatedWalletSheet({
    required this.card,
    required this.wallet,
    super.key,
  });

  final WiremitCard card;
  final PhoneWallet wallet;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final apple = wallet == PhoneWallet.apple;
    void agree() => Navigator.of(context).pop(true);
    void cancel() => Navigator.of(context).pop(false);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        WmSize.lg,
        apple ? WmSize.xs : 0,
        WmSize.lg,
        WmSize.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (apple)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: cancel, child: const Text('Cancel')),
            ),
          Semantics(
            header: true,
            child: Text(
              'Add to ${wallet.label}',
              textAlign: TextAlign.center,
              style: WmType.title.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: WmSize.md),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: WmCardTile(
                last4: card.last4,
                holderName: card.holderName,
                expiry: card.expiry,
                statusLabel: 'Active',
              ),
            ),
          ),
          const SizedBox(height: WmSize.sm),
          Text(
            '${card.holderName} · Wiremit Visa debit •• ${card.last4}',
            textAlign: TextAlign.center,
            style: WmType.body.copyWith(color: tokens.text),
          ),
          const SizedBox(height: WmSize.md),
          DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.disabledFill,
              borderRadius: BorderRadius.circular(WmRadius.input),
            ),
            child: Padding(
              padding: const EdgeInsets.all(WmSize.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Wiremit card terms',
                    style: WmType.body.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: WmSize.xxs),
                  Text(
                    'By adding this card, you agree that Wiremit can share '
                    'your card details with ${wallet.label} so you can pay '
                    'with ${wallet.device}. Your balance and limits stay the '
                    'same.',
                    style: WmType.body.copyWith(
                      fontWeight: FontWeight.w500,
                      color: tokens.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: WmSize.sm),
          Text(
            'Simulated: on a real phone, ${wallet.label} shows this sheet '
            'and Wiremit can’t change it.',
            textAlign: TextAlign.center,
            style: WmType.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.text,
            ),
          ),
          const SizedBox(height: WmSize.md),
          FilledButton(onPressed: agree, child: Text(wallet.agreeLabel)),
          if (!apple) ...[
            const SizedBox(height: WmSize.xs),
            TextButton(onPressed: cancel, child: const Text('Cancel')),
          ],
        ],
      ),
    );
  }
}
