import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/kyc/kyc_models.dart';
import '../../../core/models/kyc/kyc_repository.dart';

/// The identity status for the whole app (Home's tile, Profile).
///
/// It only listens: the KYC flow writes to KycRepository, and the change
/// arrives here through statusChanges(). Neither knows the other exists.
/// The state is a plain enum, so equality comes for free.
class IdentityCubit extends Cubit<IdentityStatus> {
  IdentityCubit(this._kyc) : super(IdentityStatus.notStarted);

  final KycRepository _kyc;
  StreamSubscription<IdentityStatus>? _subscription;

  /// Called once when the cubit is created (see app.dart).
  void start() {
    _subscription ??= _kyc.statusChanges().listen(emit, onError: addError);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
