import 'package:wm_ui/wm_ui.dart';

import '../../core/ui/illustration.dart';

/// What a result page can offer. The screen that opened it decides what each
/// one does.
enum ResultAction {
  done('Done'),
  tryAgain('Try again'),
  startAgain('Start again'),
  later('Do this later');

  const ResultAction(this.label);

  final String label;
}

/// Every result page in the app: whether it's a success or a failure, its
/// picture, its words and its buttons. Add a value here and the page exists.
///
/// The brief's other results (transfer sent or failed, card added or not,
/// OTP locked, offline) join this list as their flows are built.
enum ResultKind {
  kycSubmitted(
    tone: WmResultTone.success,
    illustration: Illustration.kycInReview,
    title: 'We’re checking your details',
    message:
        'It usually takes under an hour, and we’ll let you know. Your photos '
        'are already deleted from this phone.',
    primary: ResultAction.done,
  ),
  kycOffline(
    tone: WmResultTone.failure,
    illustration: Illustration.transferFailed,
    title: 'You’re offline',
    message:
        'We couldn’t send your details. Connect to the internet and try '
        'again.',
    primary: ResultAction.tryAgain,
    secondary: ResultAction.later,
  ),
  kycRejected(
    tone: WmResultTone.failure,
    illustration: Illustration.livenessFailed,
    title: 'We couldn’t accept this check',
    message:
        'Start again with your document in good light and your whole face '
        'in view.',
    primary: ResultAction.startAgain,
    secondary: ResultAction.later,
  ),
  kycFailed(
    tone: WmResultTone.failure,
    illustration: Illustration.transferFailed,
    title: 'Something went wrong',
    message: 'We couldn’t send your details this time. Please try again.',
    primary: ResultAction.tryAgain,
    secondary: ResultAction.later,
  );

  const ResultKind({
    required this.tone,
    required this.illustration,
    required this.title,
    required this.message,
    required this.primary,
    this.secondary,
  });

  final WmResultTone tone;
  final Illustration illustration;
  final String title;
  final String message;
  final ResultAction primary;
  final ResultAction? secondary;

  /// What the phone's Back button means here: the way out if there is one,
  /// otherwise the main button.
  ResultAction get backAction => secondary ?? primary;
}
