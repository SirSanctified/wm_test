part of 'liveness_bloc.dart';

sealed class LivenessEvent {
  const LivenessEvent();
}

/// The person tapped Start (or Simulate checks).
final class LivenessStarted extends LivenessEvent {
  const LivenessStarted();
}

/// The person tapped Try again after a failure. A new order every time.
final class LivenessRetryRequested extends LivenessEvent {
  const LivenessRetryRequested();
}

/// The screen saved the photo for the check that just passed.
final class LivenessCheckCaptured extends LivenessEvent {
  const LivenessCheckCaptured();
}

/// The photo for that check couldn't be taken or saved.
final class LivenessCaptureFailed extends LivenessEvent {
  const LivenessCaptureFailed();
}

/// From the debug control: the current check can no longer pass, so its
/// countdown really runs out.
final class LivenessTimeoutForced extends LivenessEvent {
  const LivenessTimeoutForced();
}

// Internal events, added only by the bloc's own timers. Private, so no
// screen can fake a passed check.

final class _Ticked extends LivenessEvent {
  const _Ticked();
}

final class _CheckDetected extends LivenessEvent {
  const _CheckDetected();
}
