/// The plain values the identity check is made of. The vocabulary shared by the repository, the vault and the app.
library;

import '../../validators/upload_rules.dart';

enum DocumentType {
  passport(needsBack: false, widthMm: 125, heightMm: 88),
  nationalId(needsBack: true, widthMm: 85.6, heightMm: 53.98),
  drivingLicence(needsBack: true, widthMm: 85.6, heightMm: 53.98);

  const DocumentType({
    required this.needsBack,
    required this.widthMm,
    required this.heightMm,
  });

  final bool needsBack;
  final double widthMm;
  final double heightMm;

  /// For the frame: a passport page is wider for its height than a card.
  double get aspectRatio => widthMm / heightMm;
}

enum PhotoSide { front, back }

/// Where the person's identity check stands. Shown on Home and Profile.
enum IdentityStatus { notStarted, inReview, verified, rejected }

enum LivenessResult { notStarted, passed, failed }

/// A pointer to one encrypted photo kept by a PhotoVault.
///
/// An extension type: a plain String at runtime, but the compiler won't let
/// any other string be passed where a photo reference is expected.
extension type const PhotoRef(String path) {}

/// The five liveness checks.
enum LivenessCheck { lookStraight, turnLeft, turnRight, blink, smile }

class KycSubmission {
  const KycSubmission({
    required this.documentType,
    required this.front,
    required this.livenessPhotos,
    this.back,
  });

  final DocumentType documentType;
  final KycPhoto front;
  final KycPhoto? back;

  /// One photo per check, taken the moment it passed.
  final Map<LivenessCheck, KycPhoto> livenessPhotos;

  /// Every check passed and has its photo.The mock repository reads this.
  bool get livenessPassed =>
      LivenessCheck.values.every(livenessPhotos.containsKey);
}

/// One stored side of the document: where its encrypted file is, and what
/// kind of file it was. Photo review needs the kind to tell a PDF (shown as a
/// document icon) from an image (shown as a thumbnail).
final class KycPhoto {
  const KycPhoto(this.ref, this.kind);

  final PhotoRef ref;
  final UploadKind kind;

  bool get isPdf => kind == UploadKind.pdf;

  @override
  bool operator ==(Object other) =>
      other is KycPhoto && other.ref == ref && other.kind == kind;

  @override
  int get hashCode => Object.hash(ref, kind);

  /// No path: a log line should never say where a photo is kept.
  @override
  String toString() => 'KycPhoto(${kind.name})';
}

/// What a submit can come back with. Anything unexpected is an exception.
sealed class SubmitResult {
  const SubmitResult();
}

final class SubmitAccepted extends SubmitResult {
  const SubmitAccepted(this.reference);

  /// Shown on the success page so the person can quote it to support.
  final String reference;
}

final class SubmitRejected extends SubmitResult {
  const SubmitRejected();
}

final class SubmitOffline extends SubmitResult {
  const SubmitOffline();
}
