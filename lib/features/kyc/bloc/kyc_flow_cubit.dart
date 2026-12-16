import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_test/core/models/kyc/kyc_models.dart';
import 'package:wm_test/core/models/kyc/kyc_repository.dart';
import 'package:wm_test/core/models/kyc/photo_vault.dart';
import 'package:wm_test/core/validators/upload_rules.dart';

import 'kyc_flow_state.dart';

/// The identity check's shared state, from choosing a document to
/// submitting. Created by KycFlow, so it lives exactly as long as the flow,
/// and closing it deletes any photos not yet submitted.
///
/// A Cubit: the steps make plain method calls. "Ignore if busy" (droppable)
/// is done with status guards, since cubits have no transformers.
class KycFlowCubit extends Cubit<KycFlowState> {
  KycFlowCubit({
    required KycEntry entry,
    required this._kyc,
    required this._vault,
    required this._uploadsAreCopies,
  }) : super(KycFlowState(entry: entry));

  /// True on phones, where file_picker hands back its own copy (safe to
  /// delete). False on desktop, where it's the person's real file.
  final bool _uploadsAreCopies;
  final KycRepository _kyc;
  final PhotoVault _vault;

  Future<void> photoTaken(String path) =>
      _save(UploadKind.jpeg, () => _vault.storeFile(path), plainCopy: path);

  /// A camera photo: the camera's own JPEG, deleted once encrypted.
  Future<void> fileUploaded(String path, UploadKind kind) => _save(
    kind,
    () => _vault.storeFile(path, deleteOriginal: _uploadsAreCopies),
    plainCopy: _uploadsAreCopies ? path : null,
  );

  /// The bundled sample, on a device with no camera. Must be a JPEG.
  Future<void> sampleUsed(List<int> bytes, UploadKind? kind) =>
      _save(kind ?? UploadKind.jpeg, () => _vault.storeBytes(bytes));

  /// A file that failed UploadRules. On phones, file_picker's copy is an
  /// unencrypted file in the app's cache, so it goes now.
  Future<void> uploadRejected(String path) async {
    if (_uploadsAreCopies) await _deletePlain(path);
  }

  /// Returns whether it was saved, so the page can move on or fail.
  Future<bool> livenessPhotoTaken(LivenessCheck check, String path) =>
      _saveLivenessPhoto(check, UploadKind.jpeg, () => _vault.storeFile(path));

  Future<bool> livenessSampleUsed(
    LivenessCheck check,
    List<int> bytes,
    UploadKind kind,
  ) => _saveLivenessPhoto(check, kind, () => _vault.storeBytes(bytes));

  Future<bool> _saveLivenessPhoto(
    LivenessCheck check,
    UploadKind kind,
    Future<PhotoRef> Function() store,
  ) async {
    final PhotoRef ref;
    try {
      ref = await store();
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      return false;
    }
    if (isClosed) {
      await _vault.delete(ref);
      return false;
    }
    final replaced = state.livenessPhotos[check];
    if (replaced != null) unawaited(_vault.delete(replaced.ref));
    emit(
      state.copyWith(
        livenessPhotos: Map<LivenessCheck, KycPhoto>.unmodifiable({
          ...state.livenessPhotos,
          check: KycPhoto(ref, kind),
        }),
      ),
    );
    return true;
  }

  /// A new attempt: Start, Try again, or Redo check from Photo review.
  void livenessRestarted() {
    final old = state.livenessPhotos.values.toList();
    if (old.isEmpty && state.liveness == LivenessResult.notStarted) return;
    unawaited(_deletePhotos(old));
    emit(
      state.copyWith(
        livenessPhotos: const {},
        liveness: LivenessResult.notStarted,
      ),
    );
  }

  Future<void> _save(
    UploadKind kind,
    Future<PhotoRef> Function() store, {
    String? plainCopy,
  }) async {
    final side = state.nextSide;
    if (side == null || state.isSavingPhoto) {
      // The screen disables the shutter and Upload in both cases; this is a
      // backstop. Never leave the unencrypted file behind.
      if (plainCopy != null) await _deletePlain(plainCopy);
      return;
    }
    if (state.isSavingPhoto) return; // droppable: a double tap saves once
    emit(state.copyWith(isSavingPhoto: true, photoSaveFailed: false));

    final PhotoRef ref;
    try {
      ref = await store();
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) {
        emit(state.copyWith(isSavingPhoto: false, photoSaveFailed: true));
      }
      return;
    }

    if (isClosed) {
      await _vault.delete(ref);
      return;
    }

    final photo = KycPhoto(ref, kind);
    final replaced = side == PhotoSide.front ? state.front : state.back;
    if (replaced != null) unawaited(_vault.delete(replaced.ref));
    emit(
      side == PhotoSide.front
          ? state.copyWith(front: () => photo, isSavingPhoto: false)
          : state.copyWith(back: () => photo, isSavingPhoto: false),
    );
  }

  Future<void> _deletePlain(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  void chooseDocument(DocumentType type) {
    if (type == state.documentType) return;
    // Photos of the previous document no longer fit.
    unawaited(_deletePhotos(state.photos));
    emit(
      state.copyWith(documentType: type, front: () => null, back: () => null),
    );
  }

  void retake(PhotoSide side) {
    final photo = side == PhotoSide.front ? state.front : state.back;
    if (photo == null) return;
    unawaited(_vault.delete(photo.ref));
    emit(
      side == PhotoSide.front
          ? state.copyWith(front: () => null)
          : state.copyWith(back: () => null),
    );
  }

  void livenessFinished(LivenessResult result) {
    emit(state.copyWith(liveness: result));
  }

  Future<void> submit() async {
    if (!state.canSubmit) return; // also stops a double tap
    emit(state.copyWith(submit: SubmitStatus.submitting));

    final photos = state.photos;
    final SubmitResult result;
    try {
      result = await _kyc.submit(
        KycSubmission(
          documentType: state.documentType,
          front: state.front!,
          back: state.back,
          livenessPhotos: state.livenessPhotos,
        ),
      );
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(state.copyWith(submit: SubmitStatus.failed));
      return;
    }

    // Privacy rule: photos are deleted once submitted, even if the person
    // has already left the screen.
    if (result is SubmitAccepted) await _deletePhotos(photos);
    if (isClosed) return;

    emit(switch (result) {
      SubmitAccepted(:final reference) => state.copyWith(
        submit: SubmitStatus.submitted,
        reference: () => reference,
        front: () => null,
        back: () => null,
      ),
      SubmitRejected() => state.copyWith(submit: SubmitStatus.rejected),
      SubmitOffline() => state.copyWith(submit: SubmitStatus.offline),
    });
  }

  /// The person chose to leave: delete the photos now, before the flow pops.
  Future<void> cancel() async {
    await _deletePhotos(state.photos);
    if (!isClosed) {
      emit(state.copyWith(front: () => null, back: () => null));
    }
  }

  Future<void> _deletePhotos(List<KycPhoto> photos) async {
    try {
      await Future.wait(photos.map((photo) => _vault.delete(photo.ref)));
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  @override
  Future<void> close() {
    // BlocProvider doesn't await close(), so this starts the deletion and it
    // finishes shortly after. The start-up sweep in main covers an app that
    // is killed before then.
    unawaited(_deletePhotos(state.photos));
    return super.close();
  }
}
