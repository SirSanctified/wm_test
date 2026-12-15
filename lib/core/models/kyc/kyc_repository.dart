import 'dart:async';
import 'dart:math';

import '../security/secret_store.dart';
import 'kyc_models.dart';

/// The identity check, as the app sees it. The single source of truth for
/// the identity status: flows write to it, app-wide state listens to it.
abstract interface class KycRepository {
  /// The current status first, then every change.
  Stream<IdentityStatus> statusChanges();

  /// Sends the check. Expected outcomes come back as a [SubmitResult]; an
  /// exception means something unexpected went wrong.
  Future<SubmitResult> submit(KycSubmission submission);
}

/// What the debug control on Photo review can make the next submit do.
enum MockSubmitFailure {
  /// Comes back as [SubmitOffline].
  offline,

  /// Comes back as [SubmitRejected].
  rejected,

  /// Throws, as a server error would: the "Something went wrong" page.
  error,
}

/// What the mock throws for [MockSubmitFailure.error]. An [Exception], not an
/// [Error], so the cubit's `on Exception` catch turns it into the
/// "Something went wrong" page rather than a crash.
final class MockServerException implements Exception {
  const MockServerException();

  @override
  String toString() => 'MockServerException: the mock server failed';
}

/// A stand-in for the real service. It keeps the status in the SecretStore
/// so "In review" survives a restart, and turns it to verified after
/// [reviewDuration], as the brief's mock table says.
class MockKycRepository implements KycRepository {
  MockKycRepository(
    this._store, {
    Random? random,
    this.delay = const Duration(milliseconds: 900),
    this.reviewDuration = const Duration(seconds: 20),
  }) : _random = random ?? Random();

  final SecretStore _store;

  /// Injected so tests get the same reference every time.
  final Random _random;

  /// So the "submitting" state is visible.
  final Duration delay;

  /// How long the mock review takes before auto-verifying.
  final Duration reviewDuration;

  /// The debug menu can switch this on to rehearse the offline path. It
  /// stays on until switched off.
  bool simulateOffline = false;

  /// One submit only, then back to normal: set from Photo review's debug
  /// control, so Try again on the result page succeeds.
  MockSubmitFailure? _nextFailure;

  static const String _statusKey = 'kyc.status';

  final StreamController<IdentityStatus> _changes =
      StreamController<IdentityStatus>.broadcast();
  IdentityStatus? _status;
  Timer? _reviewTimer;

  /// Makes the next submit fail in the given way.
  void failNextSubmit(MockSubmitFailure failure) => _nextFailure = failure;

  Future<IdentityStatus> _current() async {
    final cached = _status;
    if (cached != null) return cached;
    final saved = await _store.read(_statusKey);
    final loaded =
        IdentityStatus.values.asNameMap()[saved] ?? IdentityStatus.notStarted;
    _status = loaded;

    // If the app restarted while still in review, resume the auto-verify timer.
    if (loaded == IdentityStatus.inReview) _scheduleAutoVerify();
    return loaded;
  }

  @override
  Stream<IdentityStatus> statusChanges() async* {
    // A broadcast stream only delivers future events, so a late subscriber
    // (Home, opened after a submit) gets the current value first.
    yield await _current();
    yield* _changes.stream;
  }

  @override
  Future<SubmitResult> submit(KycSubmission submission) async {
    await Future<void>.delayed(delay);

    final failure = _nextFailure;
    _nextFailure = null;
    switch (failure) {
      case MockSubmitFailure.offline:
        return const SubmitOffline();
      case MockSubmitFailure.rejected:
        return const SubmitRejected();
      case MockSubmitFailure.error:
        throw const MockServerException();
      case null:
        break;
    }

    if (simulateOffline) return const SubmitOffline();
    if (!submission.livenessPassed) return const SubmitRejected();
    await _setStatus(IdentityStatus.inReview);
    return SubmitAccepted(_newReference());
  }

  /// For the debug menu: pretend the review finished.
  Future<void> debugSetStatus(IdentityStatus status) => _setStatus(status);

  /// Like KYC-7Q2F-81: letters and digits that can't be misread (no O, 0,
  /// I or 1), for quoting to support.
  String _newReference() {
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String pick(int count) => List.generate(
      count,
      (_) => letters[_random.nextInt(letters.length)],
    ).join();
    return 'KYC-${pick(4)}-${10 + _random.nextInt(90)}';
  }

  Future<void> _setStatus(IdentityStatus status) async {
    _status = status;
    await _store.write(_statusKey, status.name);
    _changes.add(status);
    if (status == IdentityStatus.inReview) _scheduleAutoVerify();
  }

  void _scheduleAutoVerify() {
    _reviewTimer?.cancel();
    _reviewTimer = Timer(reviewDuration, () {
      if (_status == IdentityStatus.inReview) {
        unawaited(_setStatus(IdentityStatus.verified));
      }
    });
  }

  void dispose() {
    _reviewTimer?.cancel();
    _changes.close();
  }
}
