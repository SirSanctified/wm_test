import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../core/models/kyc/kyc_models.dart';
import '../../../core/models/kyc/kyc_repository.dart';
import '../../../core/models/kyc/photo_quality.dart';
import '../../../core/models/kyc/photo_vault.dart';
import '../../result/result_screen.dart';
import '../bloc/kyc_flow_cubit.dart';
import '../bloc/kyc_flow_state.dart';
import '../kyc_flow.dart';
import 'kyc_liveness_screen.dart';

/// Step 3 of 3, Check your photos: every photo together, once, before
/// anything is sent, and the person's consent to the check.
///
/// One row per photo: the document (front and back for cards) and the
/// selfie from the liveness check. Document photos get a quick quality
/// check; Retake goes back to Your document for that side, or runs the
/// liveness check again for the selfie.
///
/// Decrypted photos live only in this screen's State, never in the cubit,
/// and are dropped from memory and the image cache when the screen goes.
class KycPhotoReviewPage extends StatefulWidget {
  const KycPhotoReviewPage({super.key});

  @override
  State<KycPhotoReviewPage> createState() => _KycPhotoReviewPageState();
}

/// One photo, decrypted and checked.
class _Inspected {
  const _Inspected({required this.bytes, this.quality});

  const _Inspected.unreadable() : bytes = null, quality = null;

  /// Null when the photo couldn't be decrypted or decoded.
  final Uint8List? bytes;

  /// Null for a PDF, or when unreadable.
  final PhotoQuality? quality;

  bool get unreadable => bytes == null;
}

/// What's wrong with a document photo, in the order it's reported.
enum _Problem { unreadable, tooSmall, tooDark, tooBright }

class _KycPhotoReviewPageState extends State<KycPhotoReviewPage> {
  late final PhotoVault _vault;

  /// Set in debug builds when the mock is in use, for the submit-failure
  /// control. Null in release builds and with a real repository.
  MockKycRepository? _mock;
  final Map<PhotoRef, _Inspected> _inspected = {};

  /// Every image made here, thumbnails and full size, so dispose() can
  /// evict them from Flutter's image cache. One per photo, reused on rebuild.
  final Map<PhotoRef, ImageProvider> _thumbnails = {};
  final Map<PhotoRef, ImageProvider> _fullSize = {};

  /// "I confirm these photos are of me…". Off each time the screen opens,
  /// so new photos after a Retake are agreed to again.
  bool _consented = false;

  @override
  void initState() {
    super.initState();
    _vault = context.read<PhotoVault>();
    if (context.read<KycRepository>() case final MockKycRepository mock
        when kDebugMode) {
      _mock = mock;
    }
    // The photos can't change while this screen is open: Retake and Redo
    // check both leave it. So one load is enough.
    final flow = context.read<KycFlowCubit>().state;
    for (final photo in [flow.front, flow.back, flow.lookStraightPhoto]) {
      if (photo != null) _load(photo);
    }
  }

  @override
  void dispose() {
    for (final provider in [..._thumbnails.values, ..._fullSize.values]) {
      provider.evict();
    }
    _inspected.clear();
    super.dispose();
  }

  Future<void> _load(KycPhoto photo) async {
    final result = await _inspect(photo);
    if (mounted) setState(() => _inspected[photo.ref] = result);
  }

  Future<_Inspected> _inspect(KycPhoto photo) async {
    try {
      final bytes = Uint8List.fromList(await _vault.read(photo.ref));
      if (photo.isPdf) return _Inspected(bytes: bytes);

      // Reads the size from the file's header, then decodes a 48-pixel-wide
      // copy just to measure the light. The full photo is never decoded here.
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final codec = await descriptor.instantiateCodec(targetWidth: 48);
      final frame = await codec.getNextFrame();
      final pixels = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final quality = PhotoQuality.fromSample(
        width: descriptor.width,
        height: descriptor.height,
        rgba: pixels?.buffer.asUint8List() ?? const [],
      );
      frame.image.dispose();
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
      return _Inspected(bytes: bytes, quality: quality);
    } on Object {
      // A file that fails to decrypt (changed on disk) or to decode.
      return const _Inspected.unreadable();
    }
  }

  /// Decoded small: a thumbnail doesn't need a 12-megapixel image in memory.
  ImageProvider _thumbnail(PhotoRef ref, Uint8List bytes) => _thumbnails
      .putIfAbsent(ref, () => ResizeImage(MemoryImage(bytes), width: 400));

  _Problem? _problemOf(KycPhoto? photo) {
    if (photo == null) return null;
    final inspected = _inspected[photo.ref];
    if (inspected == null) return null; // still checking
    if (inspected.unreadable) return _Problem.unreadable;
    final quality = inspected.quality;
    if (quality == null) return null; // a PDF: type and size already checked
    if (!quality.largeEnough) return _Problem.tooSmall;
    return switch (quality.light) {
      PhotoLight.tooDark => _Problem.tooDark,
      PhotoLight.tooBright => _Problem.tooBright,
      PhotoLight.good => null,
    };
  }

  // Actions

  void _retake(PhotoSide side) {
    context.read<KycFlowCubit>().retake(side);
    // Back to Your document, which asks for that side, then comes back to a
    // new review once it's in.
    Navigator.of(context).pop();
  }

  void _redoCheck() {
    context.read<KycFlowCubit>().livenessRestarted();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const KycLivenessPage()),
    );
  }

  Future<void> _openLarge(PhotoRef ref, Uint8List bytes, String label) async {
    final provider = _fullSize.putIfAbsent(ref, () => MemoryImage(bytes));
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(WmSize.md),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            InteractiveViewer(
              maxScale: 4,
              child: Image(image: provider, semanticLabel: label),
            ),
            Positioned(
              top: WmSize.xxs,
              right: WmSize.xxs,
              child: IconButton.filledTonal(
                icon: const Icon(Icons.close),
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onSubmitChanged(
    BuildContext context,
    KycFlowState state,
  ) async {
    final kind = switch (state.submit) {
      SubmitStatus.submitted => ResultKind.kycSubmitted,
      SubmitStatus.offline => ResultKind.kycOffline,
      SubmitStatus.rejected => ResultKind.kycRejected,
      SubmitStatus.failed => ResultKind.kycFailed,
      SubmitStatus.idle || SubmitStatus.submitting => null,
    };
    if (kind == null) return;
    final flow = context.read<KycFlowCubit>();

    if (kind == ResultKind.kycSubmitted) {
      // Replace: once it's sent there's nothing to go back to.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => ResultScreen(
            kind: kind,
            reference: state.reference,
            onAction: (_) => leaveKycFlow(context, KycOutcome.submitted),
          ),
        ),
      );
      return;
    }

    final action = await Navigator.of(context).push(ResultScreen.route(kind));
    if (!context.mounted) return;
    switch (action) {
      case ResultAction.tryAgain:
        flow.submit(); // the photos are still in the vault
      case ResultAction.startAgain:
        await flow.cancel();
        if (context.mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      case ResultAction.later || null:
        await flow.cancel();
        if (context.mounted) leaveKycFlow(context, KycOutcome.cancelled);
      case ResultAction.done:
        return;
    }
  }

  // Words

  static String _sideName(DocumentType type, PhotoSide side) =>
      switch ((type.needsBack, side)) {
        (false, _) => 'photo page',
        (true, PhotoSide.front) => 'front',
        (true, PhotoSide.back) => 'back',
      };

  static String _advice(_Problem problem, String side) => switch (problem) {
    _Problem.unreadable => 'The $side can’t be opened. Please retake it.',
    _Problem.tooSmall =>
      'The $side is too small to read. Hold your phone closer so the '
          'document fills the frame.',
    _Problem.tooDark =>
      'The $side is too dark. Move closer to a window or lamp.',
    _Problem.tooBright =>
      'The $side has glare. Tilt it away from the light and retake it.',
  };

  static String _documentName(DocumentType type) => switch (type) {
    DocumentType.passport => 'Passport',
    DocumentType.nationalId => 'National ID',
    DocumentType.drivingLicence => 'Driving licence',
  };

  /// The row's one line under its title: "Clear and readable", or what's
  /// wrong. Null while the photo is still being checked.
  _Status? _statusOf(KycPhoto photo) {
    final inspected = _inspected[photo.ref];
    if (inspected == null) return null;
    if (inspected.unreadable) {
      return (label: 'Couldn’t open this photo', ok: false);
    }
    final quality = inspected.quality;
    if (quality == null) {
      final mb = (inspected.bytes!.length / 1000000).toStringAsFixed(1);
      return (label: 'PDF, $mb MB', ok: true);
    }
    final problems = [
      if (!quality.largeEnough) 'Too small to read',
      switch (quality.light) {
        PhotoLight.good => null,
        PhotoLight.tooDark => 'Too dark',
        PhotoLight.tooBright => 'Glare',
      },
    ].nonNulls;
    return problems.isEmpty
        ? (label: 'Clear and readable', ok: true)
        : (label: problems.join(' · '), ok: false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final flow = context.watch<KycFlowCubit>().state;
    final front = flow.front;
    final back = flow.back;
    final face = flow.lookStraightPhoto;
    final type = flow.documentType;

    // The first document photo with a problem decides the banner and the
    // main button.
    final problem = [
      if (_problemOf(front) case final p?) (PhotoSide.front, p),
      if (_problemOf(back) case final p?) (PhotoSide.back, p),
    ].firstOrNull;

    final checked = [
      front,
      back,
      face,
    ].nonNulls.every((photo) => _inspected.containsKey(photo.ref));
    final submitting = flow.submit == SubmitStatus.submitting;
    final canSubmit = flow.canSubmit && checked;

    final submit = canSubmit && _consented && !submitting
        ? () => context.read<KycFlowCubit>().submit()
        : null;

    return BlocListener<KycFlowCubit, KycFlowState>(
      listenWhen: (previous, current) => previous.submit != current.submit,
      listener: _onSubmitChanged,
      child: Scaffold(
        backgroundColor: tokens.background,
        body: SafeArea(
          child: Column(
            children: [
              const _Header(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    WmSize.lg,
                    WmSize.md,
                    WmSize.lg,
                    WmSize.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (front != null)
                        _documentRow(front, PhotoSide.front, type),
                      if (back != null) ...[
                        const SizedBox(height: WmSize.sm),
                        _documentRow(back, PhotoSide.back, type),
                      ],
                      if (face != null) ...[
                        const SizedBox(height: WmSize.sm),
                        _selfieRow(face),
                      ],
                      if (problem case (final side, final what)) ...[
                        const SizedBox(height: WmSize.sm),
                        _ProblemBanner(
                          message: _advice(what, _sideName(type, side)),
                        ),
                      ],
                      const SizedBox(height: WmSize.lg),
                      _Consent(
                        value: _consented,
                        onChanged: submitting
                            ? null
                            : (value) => setState(() => _consented = value),
                      ),
                      const SizedBox(height: WmSize.sm),
                      const _PrivacyNote(),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  WmSize.lg,
                  WmSize.xs,
                  WmSize.lg,
                  WmSize.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (problem case (final side, final what)) ...[
                      FilledButton(
                        onPressed: submitting ? null : () => _retake(side),
                        child: Text('Retake the ${_sideName(type, side)}'),
                      ),
                      const SizedBox(height: WmSize.xs),
                      // A heuristic can be wrong; never leave the person
                      // stuck. An unreadable photo can't be sent, though.
                      TextButton(
                        onPressed: what != _Problem.unreadable ? submit : null,
                        child: const Text('Submit anyway'),
                      ),
                    ] else
                      FilledButton(
                        onPressed: submit,
                        child: submitting
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text('Submit'),
                      ),
                    if (_mock case final mock?)
                      _DebugSubmitFailure(
                        onPicked: (failure) {
                          mock.failNextSubmit(failure);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  'The next submit will fail: ${_debugLabel(failure)}.',
                                ),
                              ),
                            );
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _documentRow(KycPhoto photo, PhotoSide side, DocumentType type) {
    final inspected = _inspected[photo.ref];
    final bytes = inspected?.bytes;
    final document = _documentName(type);
    final title = type.needsBack
        ? '$document ${side == PhotoSide.front ? 'front' : 'back'}'
        : '$document photo page';
    return _PhotoRow(
      title: title,
      status: _statusOf(photo),
      thumbnail: switch (inspected) {
        null => const _Thumbnail.loading(),
        _ when photo.isPdf => const _Thumbnail.pdf(),
        _ when bytes == null => const _Thumbnail.unreadable(),
        _ => _Thumbnail.image(_thumbnail(photo.ref, bytes)),
      },
      retakeSemantics: 'Retake the ${_sideName(type, side)}',
      onRetake: () => _retake(side),
      onOpen: bytes != null && !photo.isPdf
          ? () => _openLarge(
              photo.ref,
              bytes,
              'Photo of the ${_sideName(type, side)}',
            )
          : null,
    );
  }

  Widget _selfieRow(KycPhoto photo) {
    final bytes = _inspected[photo.ref]?.bytes;
    return _PhotoRow(
      title: 'Selfie check',
      status: const (label: 'Liveness passed', ok: true),
      thumbnail: bytes == null
          ? const _Thumbnail.loading(round: true)
          : _Thumbnail.image(_thumbnail(photo.ref, bytes), round: true),
      // Retaking the selfie means doing the liveness check again.
      retakeSemantics: 'Retake the selfie check',
      onRetake: _redoCheck,
      onOpen: bytes != null
          ? () => _openLarge(photo.ref, bytes, 'Photo of your face')
          : null,
    );
  }
}

typedef _Status = ({String label, bool ok});

String _debugLabel(MockSubmitFailure failure) => switch (failure) {
  MockSubmitFailure.offline => 'offline',
  MockSubmitFailure.rejected => 'rejected',
  MockSubmitFailure.error => 'server error',
};

/// Debug builds only, like Liveness's "let this check time out": makes the
/// next submit fail, so each failure result page can be seen. Try again on
/// the result page then succeeds.
class _DebugSubmitFailure extends StatelessWidget {
  const _DebugSubmitFailure({required this.onPicked});

  final ValueChanged<MockSubmitFailure> onPicked;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return PopupMenuButton<MockSubmitFailure>(
      tooltip: 'Debug: make the next submit fail',
      onSelected: onPicked,
      itemBuilder: (context) => [
        for (final failure in MockSubmitFailure.values)
          PopupMenuItem(
            value: failure,
            child: Text('Fail: ${_debugLabel(failure)}'),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          child: Text(
            'Debug: make the next submit fail',
            style: WmType.body.copyWith(
              color: tokens.text,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(WmSize.xxs, WmSize.xxs, WmSize.lg, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back to your document',
                color: tokens.text,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: WmSize.xxs),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Check your photos',
                    style: WmType.title.copyWith(color: tokens.text),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              WmSize.lg - WmSize.xxs,
              WmSize.xs,
              0,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: tokens.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: WmSize.xs),
                Text(
                  'Step 3 of 3: Review',
                  style: WmType.caption.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.title,
    required this.status,
    required this.thumbnail,
    required this.retakeSemantics,
    required this.onRetake,
    required this.onOpen,
  });

  final String title;

  /// Null while the photo is being checked.
  final _Status? status;
  final Widget thumbnail;

  /// Says which photo, since every row has a Retake.
  final String retakeSemantics;
  final VoidCallback onRetake;

  /// Opens the photo full size; null while it's loading, or for a PDF.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final status = this.status;
    final problem = status != null && !status.ok;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(WmRadius.card),
        border: Border.all(color: problem ? tokens.error : tokens.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          WmSize.sm,
          WmSize.sm,
          WmSize.xxs,
          WmSize.sm,
        ),
        child: Row(
          children: [
            Semantics(
              button: onOpen != null,
              label: onOpen != null ? 'Open $title full size' : null,
              child: GestureDetector(onTap: onOpen, child: thumbnail),
            ),
            const SizedBox(width: WmSize.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: WmType.body.copyWith(
                      color: tokens.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (problem) ...[
                        Icon(
                          Icons.error_outline,
                          size: 14,
                          color: tokens.errorText,
                        ),
                        const SizedBox(width: WmSize.xxs),
                      ],
                      Flexible(
                        child: Text(
                          status?.label ?? 'Checking…',
                          style: WmType.caption.copyWith(
                            color: problem
                                ? tokens.errorText
                                : tokens.textSecondary,
                            fontWeight: problem
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onRetake,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: WmSize.sm),
              ),
              child: Text('Retake', semanticsLabel: retakeSemantics),
            ),
          ],
        ),
      ),
    );
  }
}

/// The picture at the start of a row: a photo, a PDF icon, a loading
/// placeholder, or a sign that the photo couldn't be opened.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail.image(ImageProvider this.image, {this.round = false})
    : icon = null,
      loading = false;

  const _Thumbnail.loading({this.round = false})
    : image = null,
      icon = null,
      loading = true;

  const _Thumbnail.pdf()
    : image = null,
      icon = Icons.picture_as_pdf_outlined,
      loading = false,
      round = false;

  const _Thumbnail.unreadable()
    : image = null,
      icon = Icons.broken_image_outlined,
      loading = false,
      round = false;

  final ImageProvider? image;
  final IconData? icon;
  final bool loading;

  /// The selfie is shown in a circle, as in the designs.
  final bool round;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final image = this.image;
    final icon = this.icon;

    final Widget inside;
    if (image != null) {
      inside = Image(
        image: image,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      );
    } else if (icon != null) {
      inside = Icon(icon, color: tokens.text, size: 24);
    } else {
      inside = loading
          ? const Center(
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : const SizedBox.shrink();
    }

    final size = round ? const Size(48, 48) : const Size(64, 48);
    final background = image != null || loading
        ? const Color(0xFF1C2422)
        : tokens.surfaceMuted;
    return Container(
      width: size.width,
      height: size.height,
      clipBehavior: Clip.antiAlias,
      decoration: round
          ? BoxDecoration(color: background, shape: BoxShape.circle)
          : BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(WmRadius.input),
            ),
      alignment: Alignment.center,
      child: SizedBox.expand(child: inside),
    );
  }
}

class _ProblemBanner extends StatelessWidget {
  const _ProblemBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.errorTint,
          borderRadius: BorderRadius.circular(WmRadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(WmSize.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, color: tokens.errorText, size: 20),
              const SizedBox(width: WmSize.xs),
              Expanded(
                child: Text(
                  message,
                  style: WmType.caption.copyWith(
                    color: tokens.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "I confirm these photos are of me…": Submit waits for it.
class _Consent extends StatelessWidget {
  const _Consent({required this.value, required this.onChanged});

  final bool value;

  /// Null while submitting.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final onChanged = this.onChanged;
    final toggle = onChanged == null ? null : () => onChanged(!value);
    // The whole row is the target, so the box itself can sit flush with
    // the photo rows above, as in the designs.
    return MergeSemantics(
      child: InkWell(
        onTap: toggle,
        borderRadius: BorderRadius.circular(WmRadius.input),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: WmSize.xxs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: value,
                onChanged: toggle == null ? null : (_) => toggle(),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: WmSize.xs),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'I confirm these photos are of me and agree to Wiremit '
                    'checking them to verify my identity.',
                    style: WmType.body.copyWith(
                      fontSize: 14,
                      color: tokens.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(
            Icons.lock_outline,
            size: 16,
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(width: WmSize.xs),
        Expanded(
          child: Text(
            'Your photos are encrypted on this phone and deleted once you '
            'submit or cancel.',
            style: WmType.caption.copyWith(color: tokens.textSecondary),
          ),
        ),
      ],
    );
  }
}
