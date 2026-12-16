import 'package:flutter/foundation.dart';

enum OtpStatus {
  /// Typing, or ready to type.
  entering,

  /// The code is with the server.
  verifying,

  /// The server said the code is wrong.
  invalid,

  /// The server said the code has expired.
  expired,

  /// The right code: the screen closes.
  verified,
}

@immutable
class OtpState {
  const OtpState({
    this.code = '',
    this.status = OtpStatus.entering,
    this.sending = true,
    this.sentToLast4,
    this.resendIn = 0,
  });

  final String code;
  final OtpStatus status;

  /// True while a code is on its way, the first one included.
  final bool sending;

  /// The last four digits of the number the code went to. Null until the
  /// first one is sent.
  final String? sentToLast4;

  /// Seconds until another code can be asked for. Zero means now.
  final int resendIn;

  /// Only a complete code that hasn't been checked yet can be sent, so the
  /// same wrong code isn't checked twice.
  bool get canVerify => code.length == 6 && status == OtpStatus.entering;

  bool get showsError =>
      status == OtpStatus.invalid || status == OtpStatus.expired;

  bool get canResend =>
      !sending && resendIn == 0 && status != OtpStatus.verifying;

  OtpState copyWith({
    String? code,
    OtpStatus? status,
    bool? sending,
    String? sentToLast4,
    int? resendIn,
  }) {
    return OtpState(
      code: code ?? this.code,
      status: status ?? this.status,
      sending: sending ?? this.sending,
      sentToLast4: sentToLast4 ?? this.sentToLast4,
      resendIn: resendIn ?? this.resendIn,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OtpState &&
      other.code == code &&
      other.status == status &&
      other.sending == sending &&
      other.sentToLast4 == sentToLast4 &&
      other.resendIn == resendIn;

  @override
  int get hashCode => Object.hash(code, status, sending, sentToLast4, resendIn);

  // No code here: the screen's state is logged, and a code is a secret.
  @override
  String toString() =>
      'OtpState($status, ${code.length} digits, sending: $sending, '
      'resendIn: $resendIn)';
}
