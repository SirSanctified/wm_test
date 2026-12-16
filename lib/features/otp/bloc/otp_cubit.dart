import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/security/otp_repository.dart';
import 'otp_state.dart';

export 'otp_state.dart';

/// One code check: sends the SMS, checks what's typed, and counts down to
/// when another code can be asked for.
class OtpCubit extends Cubit<OtpState> {
  OtpCubit(this._otp, {this.resendAfter = 30}) : super(const OtpState());

  final OtpRepository _otp;

  /// Seconds before another code can be asked for.
  final int resendAfter;

  Timer? _countdown;

  /// Sends the first code. Called once, when the screen opens.
  Future<void> start() => _send();

  /// Asks for a new code. The old one stops counting, so the boxes clear.
  Future<void> resend() async {
    if (!state.canResend) return;
    await _send();
  }

  Future<void> _send() async {
    emit(state.copyWith(sending: true, code: '', status: OtpStatus.entering));
    try {
      final last4 = await _otp.sendCode();
      if (isClosed) return;
      emit(state.copyWith(sending: false, sentToLast4: last4));
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      // Nothing was sent, but the person can still type a code they have,
      // or ask again once the countdown ends.
      emit(state.copyWith(sending: false));
    }
    _startCountdown();
  }

  void _startCountdown() {
    _countdown?.cancel();
    emit(state.copyWith(resendIn: resendAfter));
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = state.resendIn - 1;
      if (left <= 0) timer.cancel();
      emit(state.copyWith(resendIn: left < 0 ? 0 : left));
    });
  }

  void codeChanged(String code) {
    if (state.status == OtpStatus.verifying ||
        state.status == OtpStatus.verified) {
      return;
    }
    // Any new typing clears the error.
    emit(state.copyWith(code: code, status: OtpStatus.entering));
  }

  Future<void> verify() async {
    if (!state.canVerify) return; // also stops double taps
    emit(state.copyWith(status: OtpStatus.verifying));

    final OtpResult result;
    try {
      result = await _otp.verify(state.code);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(state.copyWith(status: OtpStatus.entering));
      return;
    }
    if (isClosed) return; // the person left while we waited

    switch (result) {
      case OtpResult.verified:
        _countdown?.cancel();
        emit(state.copyWith(status: OtpStatus.verified));
      case OtpResult.invalid:
        emit(state.copyWith(status: OtpStatus.invalid));
      case OtpResult.expired:
        // An expired code can't be fixed by retyping: a new one is allowed
        // straight away, whatever the countdown says.
        _countdown?.cancel();
        emit(state.copyWith(status: OtpStatus.expired, resendIn: 0));
    }
  }

  @override
  Future<void> close() {
    _countdown?.cancel(); // no emit after the screen is gone
    return super.close();
  }
}
