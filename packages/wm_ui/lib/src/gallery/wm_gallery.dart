import 'package:material_ui/material_ui.dart';

import '../components/wm_card_tile.dart';
import '../components/wm_code_input.dart';
import '../components/wm_detail_rows.dart';
import '../components/wm_error_state.dart';
import '../components/wm_keypad.dart';
import '../components/wm_panel.dart';
import '../components/wm_pin_dots.dart';
import '../components/wm_pin_sheet_result.dart';
import '../components/wm_result_page.dart';
import '../components/wm_rows.dart';
import '../components/wm_segmented_control.dart';
import '../components/wm_skeleton.dart';
import '../components/wm_status_pill.dart';
import '../components/wm_step_indicator.dart';
import '../components/wm_tip_list.dart';
import '../components/wm_wallet_button.dart';
import '../theme/contrast.dart';
import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';

/// The component library: every wm_ui token and component on one page,
/// live, in whichever theme the app is in. Opened from Profile.
///
/// It uses no app code, so what's here is exactly what wm_ui ships, and
/// the states the app rarely reaches (frozen, failed, disabled) are a
/// scroll away instead of a debug menu away.
class WmGallery extends StatelessWidget {
  const WmGallery({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const WmGallery());

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    const gap = SizedBox(height: WmSize.xl);

    return Scaffold(
      backgroundColor: t.background,
      appBar: AppBar(
        title: Text(
          'Component library',
          style: WmType.title.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              WmSize.lg,
              WmSize.xs,
              WmSize.lg,
              WmSize.xl,
            ),
            children: [
              Text(
                'Everything in wm_ui, live. It follows the app\'s theme: '
                'switch Dark mode in Profile to see the other one.',
                style: WmType.body.copyWith(color: t.textSecondary),
              ),
              gap,
              const _Colours(),
              gap,
              const _Type(),
              gap,
              const _Buttons(),
              gap,
              const _Pills(),
              gap,
              const _Inputs(),
              gap,
              const _Pin(),
              gap,
              const _Card(),
              gap,
              const _Rows(),
              gap,
              const _Feedback(),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small label over one example: "Frozen", "Error".
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: WmSize.md, bottom: WmSize.xs),
      child: Text(
        text,
        style: WmType.caption.copyWith(
          fontWeight: FontWeight.w700,
          color: WmTokens.of(context).textSecondary,
        ),
      ),
    );
  }
}

class _Colours extends StatelessWidget {
  const _Colours();

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
          .toUpperCase();

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final surfaces = [
      ('background', t.background),
      ('surface', t.surface),
      ('surfaceMuted', t.surfaceMuted),
      ('line', t.line),
      ('outline', t.outline),
      ('primary', t.primary),
      ('brand', t.brand),
    ];
    // The pairs the app draws, each with its contrast: 4.5:1 for text,
    // 3:1 for edges (WCAG 1.4.3 and 1.4.11).
    final pairs = [
      ('text on background', t.text, t.background),
      ('textSecondary on surface', t.textSecondary, t.surface),
      ('primaryText on surface', t.primaryText, t.surface),
      ('onPrimary on primary', t.onPrimary, t.primary),
      ('onPrimaryTint on primaryTint', t.onPrimaryTint, t.primaryTint),
      ('onBrand on brand', t.onBrand, t.brand),
      ('onBrandMuted on brand', t.onBrandMuted, t.brand),
      ('successText on successTint', t.successText, t.successTint),
      ('warningText on warningTint', t.warningText, t.warningTint),
      ('errorText on errorTint', t.errorText, t.errorTint),
      ('onError on error', t.onError, t.error),
      ('outline on surface (edge)', t.outline, t.surface),
    ];

    return WmSection(
      title: 'Colours',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: WmSize.sm,
            runSpacing: WmSize.sm,
            children: [
              for (final (name, colour) in surfaces)
                SizedBox(
                  width: 80,
                  child: Column(
                    children: [
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: colour,
                          borderRadius: BorderRadius.circular(WmRadius.input),
                          border: Border.all(color: t.line),
                        ),
                      ),
                      const SizedBox(height: WmSize.xxs),
                      // Long token names shrink rather than wrap.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          textAlign: TextAlign.center,
                          style: WmType.caption.copyWith(
                            fontSize: 11,
                            color: t.text,
                          ),
                        ),
                      ),
                      Text(
                        _hex(colour),
                        style: WmType.caption.copyWith(
                          fontSize: 11,
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const _Label('Pairs, with their contrast'),
          for (final (name, ink, fill) in pairs)
            Padding(
              padding: const EdgeInsets.only(bottom: WmSize.xxs),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: WmSize.sm,
                  vertical: WmSize.xs,
                ),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(WmRadius.input),
                  border: Border.all(color: t.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: WmType.body.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ),
                    Text(
                      '${contrastRatio(ink, fill).toStringAsFixed(2)}:1',
                      style: WmType.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Type extends StatelessWidget {
  const _Type();

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final styles = [
      ('display', WmType.display, r'$1,240.50'),
      ('title', WmType.title, 'Check your photos'),
      ('heading', WmType.heading, 'Recent activity'),
      ('body', WmType.body, 'Your photos are encrypted on this phone.'),
      ('caption', WmType.caption, 'Step 3 of 3: Review'),
      ('button', WmType.button, 'Send money'),
    ];
    return WmSection(
      title: 'Type',
      child: WmPanel(
        padding: const EdgeInsets.all(WmSize.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (name, style, sample) in styles) ...[
              Text(
                '$name · ${style.fontSize?.round()}/${_weight(style)}',
                style: WmType.caption.copyWith(color: t.textSecondary),
              ),
              Text(sample, style: style.copyWith(color: t.text)),
              const SizedBox(height: WmSize.sm),
            ],
          ],
        ),
      ),
    );
  }

  static String _weight(TextStyle style) =>
      '${(style.fontWeight ?? FontWeight.w400).value}';
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) {
    void tapped() {}
    return WmSection(
      title: 'Buttons',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(onPressed: tapped, child: const Text('Primary')),
          const SizedBox(height: WmSize.xs),
          OutlinedButton(onPressed: tapped, child: const Text('Secondary')),
          const SizedBox(height: WmSize.xs),
          TextButton(onPressed: tapped, child: const Text('Text')),
          const SizedBox(height: WmSize.xs),
          const FilledButton(onPressed: null, child: Text('Disabled')),
        ],
      ),
    );
  }
}

class _Pills extends StatelessWidget {
  const _Pills();

  @override
  Widget build(BuildContext context) {
    return const WmSection(
      title: 'Status pills',
      child: Wrap(
        spacing: WmSize.xs,
        runSpacing: WmSize.xs,
        children: [
          WmStatusPill(label: 'Completed', tone: WmTone.success),
          WmStatusPill(label: 'Pending', tone: WmTone.warning),
          WmStatusPill(label: 'Failed', tone: WmTone.error),
          WmStatusPill(label: 'Cancelled', tone: WmTone.neutral),
        ],
      ),
    );
  }
}

class _Inputs extends StatefulWidget {
  const _Inputs();

  @override
  State<_Inputs> createState() => _InputsState();
}

class _InputsState extends State<_Inputs> {
  String _filter = 'All';
  bool _codeWrong = false;

  @override
  Widget build(BuildContext context) {
    return WmSection(
      title: 'Inputs',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WmSegmentedControl<String>(
            semanticLabel: 'Filter',
            segments: const [
              WmSegment(value: 'All', label: 'All'),
              WmSegment(value: 'Sent', label: 'Sent'),
              WmSegment(value: 'Failed', label: 'Failed'),
            ],
            selected: _filter,
            onChanged: (value) => setState(() => _filter = value),
          ),
          const _Label('Code input: 123456 is right, anything else is wrong'),
          WmCodeInput(
            semanticLabel: 'Example code',
            hasError: _codeWrong,
            onChanged: (_) {
              if (_codeWrong) setState(() => _codeWrong = false);
            },
            onCompleted: (code) =>
                setState(() => _codeWrong = code != '123456'),
          ),
          const _Label('Step indicator: bars and dots'),
          const WmStepIndicator(total: 3, current: 2),
          const SizedBox(height: WmSize.md),
          const WmStepIndicator(
            total: 4,
            current: 1,
            type: WmIndicatorType.dot,
          ),
        ],
      ),
    );
  }
}

class _Pin extends StatefulWidget {
  const _Pin();

  @override
  State<_Pin> createState() => _PinState();
}

class _PinState extends State<_Pin> {
  /// How many keys are down: the dots only ever show a count.
  int _filled = 0;

  Future<void> _openSheet() async {
    final result = await showWmPinSheet<bool>(
      context,
      title: 'Enter your PIN',
      message: 'In the library, 135790 is right.',
      onSubmit: (pin) async {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        return pin == '135790' ? true : null;
      },
    );
    if (!mounted || result == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (result) {
            WmPinAccepted() => 'PIN accepted.',
            WmPinTooManyTries() => 'Too many wrong PINs.',
          }),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return WmSection(
      title: 'PIN',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: WmPinDots(filled: _filled)),
          const SizedBox(height: WmSize.md),
          WmKeypad(
            onDigit: (_) => setState(() => _filled = (_filled + 1).clamp(0, 6)),
            onDelete: () => setState(() => _filled = (_filled - 1).clamp(0, 6)),
          ),
          const SizedBox(height: WmSize.md),
          OutlinedButton(
            onPressed: _openSheet,
            child: const Text('Open the PIN sheet'),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card();

  @override
  Widget build(BuildContext context) {
    void tapped() {}
    return WmSection(
      title: 'Card',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WmCardTile(
            last4: '4147',
            holderName: 'Rudo Moyo',
            expiry: '08/29',
            statusLabel: 'Active',
          ),
          const _Label('Frozen'),
          const WmCardTile(
            last4: '4147',
            holderName: 'Rudo Moyo',
            expiry: '08/29',
            statusLabel: 'Frozen',
            frozen: true,
          ),
          const _Label('Details shown, after the PIN'),
          const WmCardTile(
            last4: '4147',
            holderName: 'Rudo Moyo',
            expiry: '08/29',
            number: '4000 1200 0004 4147',
            cvv: '382',
            statusLabel: 'Active',
          ),
          const _Label('Loading'),
          const WmCardTile.loading(),
          const _Label('Wallet button: ready, adding, added, unavailable'),
          for (final state in WmWalletButtonState.values) ...[
            WmWalletButton(onPressed: tapped, state: state),
            const SizedBox(height: WmSize.xs),
          ],
        ],
      ),
    );
  }
}

class _Rows extends StatefulWidget {
  const _Rows();

  @override
  State<_Rows> createState() => _RowsState();
}

class _RowsState extends State<_Rows> {
  bool _on = true;

  @override
  Widget build(BuildContext context) {
    return WmSection(
      title: 'Rows',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WmRowGroup(
            children: [
              WmSwitchRow(
                label: 'Contactless payments',
                value: _on,
                onChanged: (value) => setState(() => _on = value),
              ),
              const WmSwitchRow(
                label: 'Saving…',
                subtitle: 'Disabled while a change is on its way.',
                value: true,
                onChanged: null,
              ),
              WmLinkRow(
                label: 'Auto-lock',
                value: 'After 1 minute',
                onTap: () {},
              ),
              const WmLinkRow(
                label: 'Identity',
                subtitle: 'ID and liveness check done',
                trailing: WmStatusPill(label: 'Verified', tone: WmTone.success),
              ),
            ],
          ),
          const _Label('Detail rows'),
          const WmDetailRows(
            rows: [
              WmDetailRow('You send', value: r'$120.00', tabular: true),
              WmDetailRow('Fee', value: r'$2.40', tabular: true),
              WmDetailRow(
                'Total',
                value: r'$122.40',
                strong: true,
                tabular: true,
              ),
            ],
          ),
          const _Label('Tip list'),
          const WmTipList(
            tips: [
              WmTip(
                'Good light',
                icon: Icons.light_mode_outlined,
                detail: 'Face a window, not a lamp behind you.',
              ),
              WmTip(
                'All four corners',
                icon: Icons.crop_free_rounded,
                detail: 'Keep the whole document in the frame.',
              ),
            ],
            footnote: 'Error NET-504 · Ref WM-8F3K-29QD',
          ),
        ],
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback();

  void _openResult(BuildContext context, WmResultTone tone) {
    final success = tone == WmResultTone.success;
    final navigator = Navigator.of(context, rootNavigator: true);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (context) {
          final t = WmTokens.of(context);
          return WmResultPage(
            tone: tone,
            illustration: Icon(
              success ? Icons.check_circle_outline : Icons.error_outline,
              size: 120,
              color: success ? t.successText : t.errorText,
            ),
            title: success ? 'Money sent' : 'We couldn’t send it',
            message: success
                ? r'$120.00 is on its way to Tendai.'
                : 'Nothing left your wallet. Try again in a minute.',
            reference: 'WM-2F7K-91QX',
            primary: (label: 'Done', onPressed: navigator.pop),
            secondary: success
                ? null
                : (label: 'Back to the library', onPressed: navigator.pop),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WmSection(
      title: 'Loading and results',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const WmPanel(
            padding: EdgeInsets.all(WmSize.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WmSkeleton.bar(width: 160, height: 14),
                SizedBox(height: WmSize.xs),
                WmSkeleton.bar(width: 96, height: 12),
                SizedBox(height: WmSize.sm),
                WmSkeleton.block(height: 56),
              ],
            ),
          ),
          const _Label('Error state'),
          WmPanel(
            child: SizedBox(
              height: 260,
              child: WmErrorState(
                title: 'We couldn’t load this',
                message: 'Check your connection and try again.',
                onRetry: () {},
              ),
            ),
          ),
          const _Label('Result page'),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openResult(context, WmResultTone.success),
                  child: const Text('Success'),
                ),
              ),
              const SizedBox(width: WmSize.xs),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openResult(context, WmResultTone.failure),
                  child: const Text('Failure'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
