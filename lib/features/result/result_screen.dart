import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../core/ui/illustration.dart';
import 'result_kind.dart';

export 'result_kind.dart';

/// Shows one [ResultKind]. The page only reports which button was tapped;
/// the flow that opened it decides what happens next.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    required this.kind,
    required this.onAction,
    this.reference,
    super.key,
  });

  final ResultKind kind;
  final ValueChanged<ResultAction> onAction;

  /// Shown on success pages, for support calls.
  final String? reference;

  /// A route that pops with the tapped [ResultAction], for flows that want
  /// to `await` the answer.
  static Route<ResultAction> route(ResultKind kind, {String? reference}) {
    return MaterialPageRoute<ResultAction>(
      builder: (context) => ResultScreen(
        kind: kind,
        reference: reference,
        onAction: (action) => Navigator.of(context).pop(action),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondary = kind.secondary;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onAction(kind.backAction);
      },
      child: WmResultPage(
        tone: kind.tone,
        illustration: IllustrationImage(kind.illustration),
        title: kind.title,
        message: kind.message,
        reference: reference,
        primary: (
          label: kind.primary.label,
          onPressed: () => onAction(kind.primary),
        ),
        secondary: secondary == null
            ? null
            : (label: secondary.label, onPressed: () => onAction(secondary)),
      ),
    );
  }
}
