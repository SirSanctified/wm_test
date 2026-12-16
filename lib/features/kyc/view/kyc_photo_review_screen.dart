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

/// Step 3 of 3: every photo together, once, before anything is sent.
///
/// The front, the back (for cards) and the look-straight photo from the
/// liveness check. Document photos get a quick quality check; Retake goes
/// back to Your document for that side, Redo check runs liveness again.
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

  List<_CheckLine> _checksFor(KycPhoto photo) {
    final inspected = _inspected[photo.ref];
    if (inspected == null) return const [];
    if (inspected.unreadable) {
      return const [(label: 'Couldn’t open this photo', ok: false)];
    }
    final quality = inspected.quality;
    if (quality == null) {
      final mb = (inspected.bytes!.length / 1000000).toStringAsFixed(1);
      return [
        (label: 'PDF, $mb MB', ok: true),
        (label: 'Under 5 MB', ok: true),
      ];
    }
    return [
      quality.largeEnough
          ? (label: 'Big enough to read', ok: true)
          : (label: 'Too small to read', ok: false),
      switch (quality.light) {
        PhotoLight.good => (label: 'Good light', ok: true),
        PhotoLight.tooDark => (label: 'Too dark', ok: false),
        PhotoLight.tooBright => (label: 'Glare', ok: false),
      },
    ];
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
                      Text(
                        'Step 3 of 3',
                        style: WmType.body.copyWith(
                          color: tokens.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: WmSize.xxs),
                      Semantics(
                        header: true,
                        child: Text(
                          'Check your photos',
                          style: WmType.title.copyWith(color: tokens.text),
                        ),
                      ),
                      const SizedBox(height: WmSize.xxs),
                      Text(
                        'Every detail should be easy to read.',
                        style: WmType.body.copyWith(color: tokens.text),
                      ),
                      const SizedBox(height: WmSize.md),
                      if (front != null)
                        _documentCard(front, PhotoSide.front, type),
                      if (back != null) ...[
                        const SizedBox(height: WmSize.sm),
                        _documentCard(back, PhotoSide.back, type),
                      ],
                      if (face != null) ...[
                        const SizedBox(height: WmSize.sm),
                        _faceCard(face),
                      ],
                      if (problem case (final side, final what)) ...[
                        const SizedBox(height: WmSize.sm),
                        _ProblemBanner(
                          message: _advice(what, _sideName(type, side)),
                        ),
                      ],
                      const SizedBox(height: WmSize.md),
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
                        onPressed:
                            canSubmit &&
                                !submitting &&
                                what != _Problem.unreadable
                            ? () => context.read<KycFlowCubit>().submit()
                            : null,
                        child: const Text('Submit anyway'),
                      ),
                    ] else
                      FilledButton(
                        onPressed: canSubmit && !submitting
                            ? () => context.read<KycFlowCubit>().submit()
                            : null,
                        child: submitting
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text('Submit for review'),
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

  Widget _documentCard(KycPhoto photo, PhotoSide side, DocumentType type) {
    final inspected = _inspected[photo.ref];
    final bytes = inspected?.bytes;
    final name = switch ((type.needsBack, side)) {
      (false, _) => 'Photo page',
      (true, PhotoSide.front) => 'Front',
      (true, PhotoSide.back) => 'Back',
    };
    return _PhotoCard(
      title: name,
      thumbnail: switch (inspected) {
        null => const _Thumbnail.loading(),
        _ when photo.isPdf => const _Thumbnail.pdf(),
        _ when bytes == null => const _Thumbnail.unreadable(),
        _ => _Thumbnail.image(_thumbnail(photo.ref, bytes)),
      },
      checks: _checksFor(photo),
      actionLabel: 'Retake',
      actionSemantics: 'Retake the ${_sideName(type, side)}',
      onAction: () => _retake(side),
      onOpen: bytes != null && !photo.isPdf
          ? () => _openLarge(
              photo.ref,
              bytes,
              'Photo of the ${_sideName(type, side)}',
            )
          : null,
    );
  }

  Widget _faceCard(KycPhoto photo) {
    final bytes = _inspected[photo.ref]?.bytes;
    return _PhotoCard(
      title: 'Your face',
      thumbnail: bytes == null
          ? const _Thumbnail.loading(oval: true)
          : _Thumbnail.image(_thumbnail(photo.ref, bytes), oval: true),
      checks: const [
        (label: 'From the look-straight check', ok: true),
        (label: 'All 5 checks passed', ok: true),
      ],
      actionLabel: 'Redo check',
      actionSemantics: 'Redo the liveness check',
      onAction: _redoCheck,
      onOpen: bytes != null
          ? () => _openLarge(photo.ref, bytes, 'Photo of your face')
          : null,
    );
  }
}

typedef _CheckLine = ({String label, bool ok});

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
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back to your document',
            color: tokens.text,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: WmSize.xs),
          Expanded(
            child: ExcludeSemantics(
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
          ),
        ],
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.title,
    required this.thumbnail,
    required this.checks,
    required this.actionLabel,
    required this.actionSemantics,
    required this.onAction,
    required this.onOpen,
  });

  final String title;
  final Widget thumbnail;
  final List<_CheckLine> checks;
  final String actionLabel;
  final String actionSemantics;
  final VoidCallback onAction;

  /// Opens the photo full size; null while it's loading, or for a PDF.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(WmRadius.card),
        border: Border.all(color: tokens.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(WmSize.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: WmType.body.copyWith(
                            color: tokens.text,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onAction,
                        style: TextButton.styleFrom(
                          foregroundColor: tokens.primary,
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: WmSize.xs,
                          ),
                        ),
                        // Says which photo, since every card has a Retake.
                        child: Text(
                          actionLabel,
                          semanticsLabel: actionSemantics,
                        ),
                      ),
                    ],
                  ),
                  if (checks.isEmpty)
                    Text(
                      'Checking…',
                      style: WmType.caption.copyWith(color: tokens.text),
                    )
                  else
                    for (final check in checks)
                      Padding(
                        padding: const EdgeInsets.only(bottom: WmSize.xxs),
                        child: Row(
                          children: [
                            Icon(
                              check.ok ? Icons.check : Icons.close,
                              size: 16,
                              color: check.ok
                                  ? tokens.successText
                                  : tokens.errorText,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                check.label,
                                style: WmType.caption.copyWith(
                                  color: check.ok
                                      ? tokens.text
                                      : tokens.errorText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The picture on the left of a card: a photo, a PDF icon, a loading
/// placeholder, or a sign that the photo couldn't be opened.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail.image(ImageProvider this.image, {this.oval = false})
    : icon = null,
      loading = false;

  const _Thumbnail.loading({this.oval = false})
    : image = null,
      icon = null,
      loading = true;

  const _Thumbnail.pdf()
    : image = null,
      icon = Icons.picture_as_pdf_outlined,
      loading = false,
      oval = false;

  const _Thumbnail.unreadable()
    : image = null,
      icon = Icons.broken_image_outlined,
      loading = false,
      oval = false;

  final ImageProvider? image;
  final IconData? icon;
  final bool loading;

  /// The face is shown in an oval, like the liveness check.
  final bool oval;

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
      inside = Icon(icon, color: tokens.text, size: 32);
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

    return Container(
      width: 112,
      height: 84,
      decoration: BoxDecoration(
        color: image != null || loading
            ? const Color(0xFF1C2422)
            : tokens.disabledFill,
        borderRadius: BorderRadius.circular(WmRadius.input),
      ),
      alignment: Alignment.center,
      child: oval
          ? SizedBox(width: 58, height: 74, child: ClipOval(child: inside))
          : ClipRRect(
              borderRadius: BorderRadius.circular(WmRadius.input),
              child: SizedBox.expand(child: inside),
            ),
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

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.lock_outline, size: 16, color: tokens.primary),
        const SizedBox(width: WmSize.xs),
        Expanded(
          child: Text(
            'Encrypted on this phone. Deleted once you submit or cancel.',
            style: WmType.caption.copyWith(color: tokens.text),
          ),
        ),
      ],
    );
  }
}
