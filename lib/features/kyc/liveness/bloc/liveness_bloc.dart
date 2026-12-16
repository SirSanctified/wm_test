import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_test/core/models/kyc/kyc_models.dart';

import '../../../../core/bloc/transformers.dart';

part 'liveness_event.dart';
part 'liveness_state.dart';

/// Five shuffled checks, 15 seconds each, with a photo taken as each one
/// passes. A Bloc, not a Cubit: taps, a per-second countdown, the check
/// detector and the camera all feed the same state.
///
/// The bloc never touches the camera. When a check passes it sets
/// `capturing`; the screen takes the photo, saves it through KycFlowCubit,
/// then adds [LivenessCheckCaptured] (or [LivenessCaptureFailed]).
///
/// Until real face detection exists, a mock "detects" each check after
/// [mockDetectAfter] of holding the prompt.
class LivenessBloc extends Bloc<LivenessEvent, LivenessState> {
  LivenessBloc({
    Random? random,
    this.secondsPerCheck = 15,
    this.mockDetectAfter = const Duration(seconds: 2),
  }) : _random = random ?? Random(),
       super(const LivenessState()) {
    // One handler, one event at a time: a tick, a detection and a saved
    // photo can never interleave.
    on<LivenessEvent>(_onEvent, transformer: sequential());
  }

  /// Injected so tests get the same order every time.
  final Random _random;
  final int secondsPerCheck;
  final Duration mockDetectAfter;

  /// The last attempt's order, so Try again always shows a different one.
  List<LivenessCheck> _lastOrder = const [];

  Timer? _ticker;
  Timer? _detector;

  void _onEvent(LivenessEvent event, Emitter<LivenessState> emit) {
    switch (event) {
      case LivenessStarted():
        if (state.phase == LivenessPhase.idle) _begin(emit);
      case LivenessRetryRequested():
        if (state.phase == LivenessPhase.failed) _begin(emit);
      case _Ticked():
        _onTicked(emit);
      case _CheckDetected():
        _onCheckDetected(emit);
      case LivenessCheckCaptured():
        _onCheckCaptured(emit);
      case LivenessCaptureFailed():
        if (state.capturing) _fail(emit, LivenessFailure.camera);
      case LivenessTimeoutForced():
        _onTimeoutForced();
    }
  }

  void _begin(Emitter<LivenessState> emit) {
    final checks = List<LivenessCheck>.of(LivenessCheck.values);
    do {
      checks.shuffle(_random);
    } while (listEquals(checks, _lastOrder));
    _lastOrder = List.unmodifiable(checks);
    emit(
      LivenessState(
        phase: LivenessPhase.running,
        checks: _lastOrder,
        secondsLeft: secondsPerCheck,
      ),
    );
    _startCheckTimers();
  }

  void _onTicked(Emitter<LivenessState> emit) {
    // A late tick, or one while the photo is being taken.
    if (state.phase != LivenessPhase.running || state.capturing) return;
    final left = state.secondsLeft - 1;
    if (left <= 0) {
      _fail(emit, LivenessFailure.timedOut);
    } else {
      emit(state.copyWith(secondsLeft: left));
    }
  }

  void _onCheckDetected(Emitter<LivenessState> emit) {
    if (state.phase != LivenessPhase.running || state.capturing) return;
    _stopTimers(); // the countdown waits for the photo
    emit(state.copyWith(capturing: true));
  }

  void _onCheckCaptured(Emitter<LivenessState> emit) {
    if (state.phase != LivenessPhase.running || !state.capturing) return;
    final next = state.current + 1;
    if (next >= state.checks.length) {
      emit(
        state.copyWith(
          phase: LivenessPhase.passed,
          current: next,
          capturing: false,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        current: next,
        secondsLeft: secondsPerCheck,
        capturing: false,
      ),
    );
    _startCheckTimers();
  }

  /// Cancels the detector so the check can never pass. The ticker keeps
  /// going, counts down to 0 and fails the attempt the normal way.
  void _onTimeoutForced() {
    if (state.phase != LivenessPhase.running || state.capturing) return;
    _detector?.cancel();
    _detector = null;
  }

  void _fail(Emitter<LivenessState> emit, LivenessFailure failure) {
    if (state.phase != LivenessPhase.running) return;
    _stopTimers();
    emit(
      state.copyWith(
        phase: LivenessPhase.failed,
        capturing: false,
        failure: failure,
      ),
    );
  }

  /// Timers never emit: they add events, and the handler does the emitting.
  void _startCheckTimers() {
    _stopTimers(); // never two at once
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => add(const _Ticked()),
    );
    // TODO: replace with results from real face detection.
    _detector = Timer(mockDetectAfter, () => add(const _CheckDetected()));
  }

  void _stopTimers() {
    _ticker?.cancel();
    _detector?.cancel();
    _ticker = null;
    _detector = null;
  }

  @override
  Future<void> close() {
    _stopTimers(); // otherwise add() after close would throw every second
    return super.close();
  }
}
