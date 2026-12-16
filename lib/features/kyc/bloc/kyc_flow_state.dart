import 'package:flutter/foundation.dart';

import '../../../core/models/kyc/kyc_models.dart';

/// Where the flow was opened from. Onboarding shows "Step 4 of 4" and the
/// progress bars; from Home, those would make no sense.
enum KycEntry { onboarding, home }

enum SubmitStatus { idle, submitting, submitted, rejected, offline, failed }

/// Everything the KYC steps share. Photo *references* only: the images stay
/// encrypted in the vault, out of memory and out of logs.
@immutable
class KycFlowState {
  const KycFlowState({
    required this.entry,
    this.documentType = DocumentType.passport,
    this.front,
    this.back,
    this.reference,
    this.liveness = LivenessResult.notStarted,
    this.livenessPhotos = const {},
    this.submit = SubmitStatus.idle,
    this.isSavingPhoto = false,
    this.photoSaveFailed = false,
  });

  final KycEntry entry;
  final DocumentType documentType;
  final KycPhoto? front;
  final KycPhoto? back;
  final LivenessResult liveness;
  final SubmitStatus submit;
  final bool isSavingPhoto;
  final bool photoSaveFailed;

  /// One photo per liveness check. Unmodifiable.
  final Map<LivenessCheck, KycPhoto> livenessPhotos;

  /// Set once a submit is accepted, for the success page.
  final String? reference;

  /// The side the screen asks for next; null once every photo is in.
  /// After a Retake, it's the side that was cleared.
  PhotoSide? get nextSide {
    if (front == null) return PhotoSide.front;
    if (documentType.needsBack && back == null) return PhotoSide.back;
    return null;
  }

  bool get photosComplete => nextSide == null;

  /// For Photo review's face card.
  KycPhoto? get lookStraightPhoto => livenessPhotos[LivenessCheck.lookStraight];

  bool get livenessComplete =>
      liveness == LivenessResult.passed &&
      livenessPhotos.length == LivenessCheck.values.length;

  bool get canSubmit =>
      photosComplete &&
      livenessComplete &&
      submit != SubmitStatus.submitting &&
      submit != SubmitStatus.submitted;

  List<KycPhoto> get photos => [
    ?front,
    ?back,
    ...livenessPhotos.values, // so every deletion covers them
  ];

  /// Nullable fields take a function, so copyWith can tell "leave it" (no
  /// argument) from "clear it" (`front: () => null`).
  KycFlowState copyWith({
    DocumentType? documentType,
    KycPhoto? Function()? front,
    KycPhoto? Function()? back,
    String? Function()? reference,
    LivenessResult? liveness,
    Map<LivenessCheck, KycPhoto>? livenessPhotos,
    SubmitStatus? submit,
    bool? isSavingPhoto,
    bool? photoSaveFailed,
  }) {
    return KycFlowState(
      entry: entry,
      documentType: documentType ?? this.documentType,
      front: front != null ? front() : this.front,
      back: back != null ? back() : this.back,
      reference: reference != null ? reference() : this.reference,
      liveness: liveness ?? this.liveness,
      livenessPhotos: livenessPhotos ?? this.livenessPhotos,
      submit: submit ?? this.submit,
      isSavingPhoto: isSavingPhoto ?? this.isSavingPhoto,
      photoSaveFailed: photoSaveFailed ?? this.photoSaveFailed,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KycFlowState &&
      other.entry == entry &&
      other.documentType == documentType &&
      other.front == front &&
      other.back == back &&
      other.liveness == liveness &&
      other.reference == reference &&
      other.submit == submit &&
      other.isSavingPhoto == isSavingPhoto &&
      other.photoSaveFailed == photoSaveFailed &&
      mapEquals(other.livenessPhotos, livenessPhotos);

  @override
  int get hashCode => Object.hash(
    entry,
    documentType,
    front,
    back,
    liveness,
    submit,
    isSavingPhoto,
    reference,
    photoSaveFailed,
    Object.hashAllUnordered(livenessPhotos.values),
  );

  @override
  String toString() =>
      'KycFlowState($entry, $documentType, front: ${front != null}, '
      'back: ${back != null}, $liveness, $submit)';
}
