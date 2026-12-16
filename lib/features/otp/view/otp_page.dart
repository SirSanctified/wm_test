import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../core/models/security/otp_repository.dart';
import '../bloc/otp_cubit.dart';

/// Asks for the 6-digit code sent by SMS before a sensitive step, such as
/// adding the card to a phone wallet. Pops true once the code is right; the
/// back button pops null.
///
/// Laid out like the OTP screen in the designs: the heading, where the code
/// went, six boxes, resend, the demo note, and Verify at the bottom.
class OtpPage extends StatelessWidget {
  const OtpPage({required this.reason, super.key});

  /// Why the code is asked for. Finishes "It confirms it's you ...", as in
  /// "before your card goes into Google Wallet".
  final String reason;

  static Route<bool> route({required String reason}) =>
      MaterialPageRoute<bool>(builder: (_) => OtpPage(reason: reason));

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OtpCubit(context.read<OtpRepository>())..start(),
      child: _OtpView(reason: reason),
    );
  }
}

class _OtpView extends StatefulWidget {
  const _OtpView({required this.reason});

  final String reason;

  @override
  State<_OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends State<_OtpView> {
  /// Held here so a new code can empty the boxes.
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<OtpCubit, OtpState>(
          listenWhen: (previous, current) =>
              previous.status != current.status &&
              current.status == OtpStatus.verified,
          listener: (context, _) => Navigator.of(context).pop(true),
        ),
        // A new code was asked for: the old digits go.
        BlocListener<OtpCubit, OtpState>(
          listenWhen: (previous, current) =>
              previous.code.isNotEmpty && current.code.isEmpty,
          listener: (_, _) => _code.clear(),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    WmSize.lg,
                    WmSize.xs,
                    WmSize.lg,
                    WmSize.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CodeSection(reason: widget.reason, controller: _code),
                      const SizedBox(height: WmSize.sm),
                      const _Resend(),
                      const SizedBox(height: WmSize.md),
                      const _DemoNote(),
                      const Spacer(),
                      const SizedBox(height: WmSize.lg),
                      const _Action(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CodeSection extends StatelessWidget {
  const _CodeSection({required this.reason, required this.controller});

  final String reason;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final state = context.watch<OtpCubit>().state; // rebuilds on change
    final cubit = context.read<OtpCubit>(); // just calls methods
    final error = _errorFor(state.status);
    final sentTo = state.sentToLast4;

    final where = switch ((state.sending, sentTo)) {
      (true, null) => 'Sending a code by SMS to your phone…',
      (_, final String last4) =>
        'We sent it by SMS to your number ending $last4. It confirms it’s '
            'you $reason.',
      (false, null) =>
        'We couldn’t send a code just now. Ask for a new one below.',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Enter the 6-digit code',
            style: WmType.title.copyWith(
              fontSize: 26,
              height: 32 / 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: WmSize.xs),
        Semantics(
          liveRegion: true, // read out when the code has gone
          child: Text(
            where,
            style: WmType.body.copyWith(color: t.textSecondary),
          ),
        ),
        const SizedBox(height: WmSize.lg),
        WmCodeInput(
          controller: controller,
          autofocus: true,
          hasError: state.showsError,
          onChanged: cubit.codeChanged,
          onCompleted: (_) => cubit.verify(),
        ),
        if (error != null) ...[
          const SizedBox(height: WmSize.xs),
          Semantics(
            liveRegion: true, // read aloud as soon as it appears
            child: Text(
              error,
              style: WmType.body.copyWith(
                color: t.errorText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

String? _errorFor(OtpStatus status) => switch (status) {
  OtpStatus.invalid => 'That code isn’t right. Check the SMS and try again.',
  OtpStatus.expired => 'That code has expired. Send a new one below.',
  _ => null,
};

/// "Didn't get it? Send a new one in 0:42", then a button once it's 0:00.
class _Resend extends StatelessWidget {
  const _Resend();

  static String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = WmTokens.of(context);
    final state = context.watch<OtpCubit>().state;
    final style = WmType.body.copyWith(color: t.textSecondary);

    final Widget content;
    if (state.sending) {
      content = const SizedBox.shrink();
    } else if (state.resendIn > 0) {
      content = Text.rich(
        TextSpan(
          style: style,
          children: [
            const TextSpan(text: 'Didn’t get it? Send a new one in '),
            TextSpan(
              text: _clock(state.resendIn),
              style: TextStyle(
                color: t.text,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    } else {
      content = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Didn’t get it? ', style: style),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: WmSize.xxs),
            ),
            onPressed: state.canResend ? context.read<OtpCubit>().resend : null,
            child: const Text('Send a new code'),
          ),
        ],
      );
    }

    // The same height whichever line shows, so nothing below jumps.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: WmSize.touchTarget),
      child: Align(alignment: Alignment.centerLeft, child: content),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OtpCubit>().state;
    final verifying = state.status == OtpStatus.verifying;

    return FilledButton(
      onPressed: state.canVerify ? context.read<OtpCubit>().verify : null,
      child: verifying
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: WmTokens.of(context).disabledText,
                semanticsLabel: 'Checking the code',
              ),
            )
          : const Text('Verify'),
    );
  }
}

/// Which codes do what, for whoever is trying the practice app. Only shown
/// with the mock, whose codes these are.
class _DemoNote extends StatelessWidget {
  const _DemoNote();

  @override
  Widget build(BuildContext context) {
    if (context.read<OtpRepository>() is! MockOtpRepository) {
      return const SizedBox.shrink();
    }
    final t = WmTokens.of(context);
    final strong = TextStyle(color: t.text, fontWeight: FontWeight.w800);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: t.line, width: WmSize.border),
        borderRadius: BorderRadius.circular(WmRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(WmSize.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WmSize.xs,
          children: [
            ExcludeSemantics(
              child: Icon(Icons.code_rounded, size: 18, color: t.textSecondary),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: WmType.caption.copyWith(
                    color: t.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  children: [
                    const TextSpan(text: 'Practice app: '),
                    TextSpan(text: MockOtpRepository.rightCode, style: strong),
                    const TextSpan(text: ' verifies, '),
                    TextSpan(
                      text: MockOtpRepository.expiredCode,
                      style: strong,
                    ),
                    const TextSpan(
                      text: ' has expired, and any other code is wrong.',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
