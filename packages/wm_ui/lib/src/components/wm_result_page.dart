import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/wm_metrics.dart';
import '../theme/wm_tokens.dart';
import '../theme/wm_type.dart';

/// Whether a result is good news or bad.
enum WmResultTone { success, failure }

/// A button on a result page: its label and what it does.
typedef RwResultButton = ({String label, VoidCallback onPressed});

/// The one layout for every result in the app: a picture, a title, a
/// message, an optional reference, and one or two buttons.
///
/// It knows nothing about the app's results or pictures: the app passes
/// them in (see ResultKind), so the gallery can show every state.
class WmResultPage extends StatefulWidget {
  const WmResultPage({
    required this.tone,
    required this.illustration,
    required this.title,
    required this.message,
    required this.primary,
    this.secondary,
    this.reference,
    this.details,
    super.key,
  });

  final WmResultTone tone;
  final Widget illustration;
  final String title;
  final String message;
  final RwResultButton primary;
  final RwResultButton? secondary;
  final String? reference;

  /// Extra content under the message, like a transfer's details card.
  final Widget? details;

  @override
  State<WmResultPage> createState() => _WmResultPageState();
}

class _WmResultPageState extends State<WmResultPage> {
  @override
  void initState() {
    super.initState();
    // Good news gets a tap you can feel. Nothing on phones without haptics.
    if (widget.tone == WmResultTone.success) HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final reference = widget.reference;
    final secondary = widget.secondary;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(WmSize.lg),
                  child: Column(
                    children: [
                      widget.illustration,
                      const SizedBox(height: WmSize.lg),
                      // Read first when the page opens.
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: WmType.title.copyWith(color: tokens.text),
                        ),
                      ),
                      const SizedBox(height: WmSize.xs),
                      Text(
                        widget.message,
                        textAlign: TextAlign.center,
                        style: WmType.body.copyWith(color: tokens.text),
                      ),
                      if (widget.details case final details?) ...[
                        const SizedBox(height: WmSize.lg),
                        details,
                      ],
                      if (reference != null) ...[
                        const SizedBox(height: WmSize.md),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(WmRadius.card),
                            border: Border.all(color: tokens.line),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: WmSize.md,
                              vertical: WmSize.xs,
                            ),
                            child: SelectableText(
                              'Reference $reference',
                              style: WmType.body.copyWith(color: tokens.text),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                WmSize.lg,
                0,
                WmSize.lg,
                WmSize.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: widget.primary.onPressed,
                    child: Text(widget.primary.label),
                  ),
                  if (secondary != null) ...[
                    const SizedBox(height: WmSize.xs),
                    TextButton(
                      onPressed: secondary.onPressed,
                      child: Text(secondary.label),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
