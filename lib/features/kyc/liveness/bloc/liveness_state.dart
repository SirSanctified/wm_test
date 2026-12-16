part of 'liveness_bloc.dart';

enum LivenessPhase { idle, running, passed, failed }

/// Why an attempt failed, so the screen can give the right advice.
enum LivenessFailure { timedOut, camera }

@immutable
class LivenessState {
  const LivenessState({
    this.phase = LivenessPhase.idle,
    this.checks = const <LivenessCheck>[],
    this.current = 0,
    this.secondsLeft = 0,
    this.capturing = false,
    this.failure,
  });

  final LivenessPhase phase;

  /// This attempt's shuffled order. Unmodifiable: every change makes a new
  /// list, so equality can see it.
  final List<LivenessCheck> checks;

  /// Index of the check in progress, and how many have passed.
  final int current;

  final int secondsLeft;

  /// The current check passed and its photo is being taken. The countdown
  /// waits, so a slow camera can't cause a timeout.
  final bool capturing;

  /// Set when [phase] is failed.
  final LivenessFailure? failure;

  LivenessCheck? get currentCheck =>
      phase == LivenessPhase.running && current < checks.length
      ? checks[current]
      : null;

  /// The check that timed out or couldn't be photographed.
  LivenessCheck? get failedCheck =>
      phase == LivenessPhase.failed && current < checks.length
      ? checks[current]
      : null;

  LivenessState copyWith({
    LivenessPhase? phase,
    int? current,
    int? secondsLeft,
    bool? capturing,
    LivenessFailure? failure,
  }) {
    return LivenessState(
      phase: phase ?? this.phase,
      checks: checks,
      current: current ?? this.current,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      capturing: capturing ?? this.capturing,
      failure: failure ?? this.failure,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LivenessState &&
      other.phase == phase &&
      listEquals(other.checks, checks) &&
      other.current == current &&
      other.secondsLeft == secondsLeft &&
      other.capturing == capturing &&
      other.failure == failure;

  @override
  int get hashCode => Object.hash(
    phase,
    Object.hashAll(checks),
    current,
    secondsLeft,
    capturing,
    failure,
  );

  @override
  String toString() =>
      'LivenessState($phase, check ${current + 1}/${checks.length}, '
      '${secondsLeft}s${capturing ? ', capturing' : ''}'
      '${failure != null ? ', $failure' : ''})';
}
