import 'dart:io' show File;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wm_ui/wm_ui.dart';

import '../../../core/ui/illustration.dart';
import '../../../core/models/kyc/kyc_models.dart';
import '../../../core/validators/upload_rules.dart';
import '../bloc/camera_permission_cubit.dart';
import '../bloc/kyc_flow_cubit.dart';
import '../kyc_flow.dart';
import '../liveness/bloc/liveness_bloc.dart';
import 'widgets/camera_access_panel.dart';
import 'widgets/camera_cover_preview.dart';
import 'kyc_photo_review_screen.dart';

// The camera screens stay dark in both themes, like the system camera app.
const Color _cameraBackground = Color(0xFF1C2422);
const Color _ovalFill = Color(0xFF33403D);
const Color _muted = Color(0xFFC3CDCB);
const Color _pass = Color(0xFF4CC98A);
const Color _passText = Color(0xFF8BE3B5);
const Color _mint = Color(0xFF5FC7B6);
const Color _onMint = Color(0xFF04211E);

/// The face used for every check on a device with no camera.
const String _sampleFace = 'assets/kyc/face_placeholder.png';

/// Step 2 of 3: five shuffled checks with the front camera, and one photo
/// taken as each check passes.
///
/// A failed attempt is shown here too, with Try again (a new order) and
/// Try later. Passing moves on to Photo review.
class KycLivenessPage extends StatelessWidget {
  const KycLivenessPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Screen-scoped: leaving the screen closes the bloc and its timers.
    return BlocProvider(
      create: (_) => LivenessBloc(),
      child: const _LivenessView(),
    );
  }
}

class _LivenessView extends StatefulWidget {
  const _LivenessView();

  @override
  State<_LivenessView> createState() => _LivenessViewState();
}

class _LivenessViewState extends State<_LivenessView> with RouteAware {
  // Kept for dispose(), where looking up the tree is no longer safe.
  late final KycFlowCubit _flow;
  late final LivenessBloc _liveness;
  late final AppLifecycleListener _lifecycle;
  RouteObserver<ModalRoute<void>>? _routeObserver;
  ModalRoute<void>? _subscribedRoute;

  CameraController? _camera;
  bool _starting = false;
  bool _wantCamera = false;

  @override
  void initState() {
    super.initState();
    _flow = context.read<KycFlowCubit>();
    _liveness = context.read<LivenessBloc>();
    _lifecycle = AppLifecycleListener(
      onInactive: _stopCamera,
      onResume: _resumeIfShown,
    );
    _checkAndStart();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is! ModalRoute<void>) return;

    RouteObserver<ModalRoute<void>>? observer;
    for (final candidate in Navigator.of(context).widget.observers) {
      if (candidate is RouteObserver<ModalRoute<void>>) {
        observer = candidate;
        break;
      }
    }
    if (observer == null ||
        (identical(_routeObserver, observer) &&
            identical(_subscribedRoute, route))) {
      return;
    }

    if (_routeObserver != null && _subscribedRoute != null) {
      _routeObserver!.unsubscribe(this);
    }
    _routeObserver = observer;
    _subscribedRoute = route;
    observer.subscribe(this, route);
  }

  @override
  void dispose() {
    if (_routeObserver != null) _routeObserver!.unsubscribe(this);
    _lifecycle.dispose();
    _wantCamera = false;
    _camera?.dispose();
    super.dispose();
  }

  @override
  void didPushNext() => _stopCamera();

  @override
  void didPopNext() => _checkAndStart();

  // Camera: the same rules as Your document, with the front lens.

  void _resumeIfShown() {
    if (ModalRoute.of(context)?.isCurrent ?? false) _checkAndStart();
  }

  Future<void> _checkAndStart() async {
    final access = await context.read<CameraPermissionCubit>().check();
    if (!mounted || access != CameraPermissionState.granted) return;
    await _startCamera();
  }

  Future<void> _allowCamera() async {
    final access = await context.read<CameraPermissionCubit>().request();
    if (!mounted || access != CameraPermissionState.granted) return;
    await _startCamera();
  }

  Future<void> _startCamera() async {
    if (_camera != null || _starting) return;
    _starting = true;
    _wantCamera = true;
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final front = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted || !_wantCamera) {
        await controller.dispose();
        return;
      }
      setState(() => _camera = controller);
    } on CameraException {
      await controller?.dispose();
      _showProblem('The camera didn’t start. Try again in a moment.');
    } finally {
      _starting = false;
    }
  }

  void _stopCamera() {
    _wantCamera = false;
    final controller = _camera;
    if (controller == null) return;
    setState(() => _camera = null);
    controller.dispose();
  }

  // One photo per check. The bloc waits (capturing) until this reports back.

  Future<void> _captureFor(LivenessCheck check) async {
    final access = context.read<CameraPermissionCubit>().state;
    if (access == CameraPermissionState.noCamera) {
      final data = await rootBundle.load(_sampleFace);
      _report(
        await _flow.livenessSampleUsed(
          check,
          data.buffer.asUint8List(),
          UploadKind.png,
        ),
      );
      return;
    }

    final controller = _camera;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      _report(false);
      return;
    }
    try {
      final picture = await controller.takePicture();
      if (!mounted) {
        // The screen closed meanwhile: never leave the plain JPEG behind.
        await File(picture.path).delete();
        return;
      }
      _report(await _flow.livenessPhotoTaken(check, picture.path));
    } on CameraException {
      _report(false);
    }
  }

  void _report(bool saved) {
    if (!mounted || _liveness.isClosed) return;
    _liveness.add(
      saved ? const LivenessCheckCaptured() : const LivenessCaptureFailed(),
    );
  }

  // Buttons

  void _start() {
    _flow.livenessRestarted(); // a clean slate, also after Redo check
    _liveness.add(const LivenessStarted());
  }

  void _tryAgain() {
    _flow.livenessRestarted();
    _liveness.add(const LivenessRetryRequested());
  }

  Future<void> _tryLater() async {
    await _flow.cancel(); // deletes every photo
    if (mounted) leaveKycFlow(context, KycOutcome.failed);
  }

  void _announce(String message) {
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
  }

  void _showProblem(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final access = context.watch<CameraPermissionCubit>().state;
    final liveness = context.watch<LivenessBloc>().state;
    final noCamera = access == CameraPermissionState.noCamera;

    return MultiBlocListener(
      listeners: [
        // A check passed: take its photo.
        BlocListener<LivenessBloc, LivenessState>(
          listenWhen: (previous, current) =>
              !previous.capturing && current.capturing,
          listener: (context, state) {
            final check = state.currentCheck;
            if (check != null) _captureFor(check);
          },
        ),
        // A new prompt: say it, and buzz for the one just passed.
        BlocListener<LivenessBloc, LivenessState>(
          listenWhen: (previous, current) =>
              current.phase == LivenessPhase.running &&
              (previous.phase != LivenessPhase.running ||
                  previous.current != current.current),
          listener: (context, state) {
            if (state.current > 0) HapticFeedback.lightImpact();
            final check = state.currentCheck;
            if (check != null) _announce(check.prompt);
          },
        ),
        BlocListener<LivenessBloc, LivenessState>(
          listenWhen: (previous, current) =>
              previous.phase != LivenessPhase.passed &&
              current.phase == LivenessPhase.passed,
          listener: (context, _) {
            HapticFeedback.lightImpact();
            _flow.livenessFinished(LivenessResult.passed);
            // Replace: Back from Photo review goes to Your document, not
            // to a finished check.
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => const KycPhotoReviewPage(),
              ),
            );
          },
        ),
        BlocListener<LivenessBloc, LivenessState>(
          listenWhen: (previous, current) =>
              previous.phase != LivenessPhase.failed &&
              current.phase == LivenessPhase.failed,
          listener: (context, _) {
            _flow.livenessFinished(LivenessResult.failed);
            _announce('We couldn’t confirm it’s you');
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: _cameraBackground,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(
                state: liveness,
                onClose: () => confirmLeaveKycFlow(context),
              ),
              _ProgressBars(state: liveness),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    WmSize.lg,
                    WmSize.lg,
                    WmSize.lg,
                    WmSize.md,
                  ),
                  child: liveness.phase == LivenessPhase.failed
                      ? _FailurePanel(state: liveness)
                      : Column(
                          children: [
                            _FaceArea(
                              access: access,
                              camera: _camera,
                              state: liveness,
                              onAllow: _allowCamera,
                              onOpenSettings: () => context
                                  .read<CameraPermissionCubit>()
                                  .openSettings(),
                            ),
                            const SizedBox(height: WmSize.lg),
                            _PromptArea(state: liveness),
                          ],
                        ),
                ),
              ),
              _BottomBar(
                state: liveness,
                noCamera: noCamera,
                canStart: _camera != null || noCamera,
                onStart: _start,
                onTryAgain: _tryAgain,
                onTryLater: _tryLater,
                onForceTimeout: kDebugMode
                    ? () => _liveness.add(const LivenessTimeoutForced())
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The words for each check. Kept with the screen: the bloc only knows the
/// checks, never how they're worded.
extension on LivenessCheck {
  String get label => switch (this) {
    LivenessCheck.lookStraight => 'Look straight',
    LivenessCheck.turnLeft => 'Turn left',
    LivenessCheck.turnRight => 'Turn right',
    LivenessCheck.blink => 'Blink',
    LivenessCheck.smile => 'Smile',
  };

  String get prompt => switch (this) {
    LivenessCheck.lookStraight => 'Look straight ahead',
    LivenessCheck.turnLeft => 'Turn your head left',
    LivenessCheck.turnRight => 'Turn your head right',
    LivenessCheck.blink => 'Blink twice',
    LivenessCheck.smile => 'Give us a smile',
  };

  String get hint => switch (this) {
    LivenessCheck.lookStraight =>
      'Keep your whole face inside the oval. This photo goes with your '
          'document.',
    LivenessCheck.turnLeft ||
    LivenessCheck.turnRight => 'Slowly, then back to the middle.',
    LivenessCheck.blink => 'A normal blink is fine.',
    LivenessCheck.smile => 'Hold it for a moment.',
  };

  /// Which way to point, for the turn checks.
  AxisDirection? get arrow => switch (this) {
    LivenessCheck.turnLeft => AxisDirection.left,
    LivenessCheck.turnRight => AxisDirection.right,
    _ => null,
  };
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.state, required this.onClose});

  final LivenessState state;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final seconds = state.secondsLeft;
    return Padding(
      padding: const EdgeInsets.fromLTRB(WmSize.xxs, WmSize.xxs, WmSize.lg, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            color: Colors.white,
            onPressed: onClose,
          ),
          Expanded(
            child: Text(
              'Liveness check',
              style: WmType.title.copyWith(color: Colors.white),
            ),
          ),
          if (state.phase == LivenessPhase.running)
            // Read on request only: announcing every second would drown
            // out the prompts.
            Semantics(
              label: '$seconds seconds left',
              excludeSemantics: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(WmRadius.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Text(
                    '0:${seconds.toString().padLeft(2, '0')} left',
                    style: WmType.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgressBars extends StatelessWidget {
  const _ProgressBars({required this.state});

  final LivenessState state;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final count = LivenessCheck.values.length;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(WmSize.lg, WmSize.sm, WmSize.lg, 0),
        child: Row(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: switch (state.phase) {
                      LivenessPhase.passed => _pass,
                      LivenessPhase.idle => Colors.white.withValues(
                        alpha: 0.22,
                      ),
                      _ when i < state.current => _pass,
                      LivenessPhase.running when i == state.current =>
                        tokens.warning,
                      _ => Colors.white.withValues(alpha: 0.22),
                    },
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The face oval with the front camera inside, or a panel when the camera
/// can't be used.
class _FaceArea extends StatelessWidget {
  const _FaceArea({
    required this.access,
    required this.camera,
    required this.state,
    required this.onAllow,
    required this.onOpenSettings,
  });

  final CameraPermissionState access;
  final CameraController? camera;
  final LivenessState state;
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final camera = this.camera;
    final noCamera = access == CameraPermissionState.noCamera;

    // No camera is handled below with the sample face, not a panel.
    final panel = noCamera
        ? null
        : CameraAccessPanel.forState(
            access,
            purpose: 'check it’s really you',
            onAllow: onAllow,
            onOpenSettings: onOpenSettings,
          );
    if (panel != null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(WmRadius.card),
        ),
        child: Padding(padding: const EdgeInsets.all(WmSize.lg), child: panel),
      );
    }

    final Widget inside;
    if (noCamera) {
      inside = Image.asset(
        _sampleFace,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } else if (camera != null) {
      inside = CameraCoverPreview(camera);
    } else {
      inside = const Center(child: CircularProgressIndicator());
    }

    final ring = state.capturing || state.phase == LivenessPhase.passed
        ? _pass
        : Colors.white.withValues(alpha: 0.5);
    final arrow = state.currentCheck?.arrow;

    return Semantics(
      label: 'Your face, inside the oval',
      child: SizedBox(
        height: 328,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 250,
              height: 320,
              child: ClipOval(
                child: ColoredBox(color: _ovalFill, child: inside),
              ),
            ),
            IgnorePointer(
              child: SizedBox(
                width: 258,
                height: 328,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: OvalBorder(side: BorderSide(color: ring, width: 4)),
                  ),
                ),
              ),
            ),
            if (arrow != null)
              Align(
                alignment: arrow == AxisDirection.left
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.warning,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    arrow == AxisDirection.left
                        ? Icons.arrow_back
                        : Icons.arrow_forward,
                    color: _cameraBackground,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PromptArea extends StatelessWidget {
  const _PromptArea({required this.state});

  final LivenessState state;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final check = state.currentCheck;
    final (step, prompt, hint) = switch (state.phase) {
      LivenessPhase.running when check != null => (
        'Check ${state.current + 1} of ${state.checks.length}',
        check.prompt,
        state.capturing ? 'Hold still…' : check.hint,
      ),
      LivenessPhase.passed => (
        'All checks done',
        'All five checks passed',
        'Next, check your photos.',
      ),
      _ => (
        'Five quick checks',
        'Fit your face in the oval',
        'Find good light and take off sunglasses. We take a photo at each '
            'check.',
      ),
    };

    return Column(
      children: [
        Text(
          step,
          style: WmType.body.copyWith(
            color: tokens.warning,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: WmSize.xxs),
        // Announced by the screen when it changes, so no live region here.
        Text(
          prompt,
          textAlign: TextAlign.center,
          style: WmType.title.copyWith(color: Colors.white),
        ),
        const SizedBox(height: WmSize.xxs),
        Text(
          hint,
          textAlign: TextAlign.center,
          style: WmType.body.copyWith(color: _muted),
        ),
        if (state.checks.isNotEmpty) ...[
          const SizedBox(height: WmSize.md),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: WmSize.xs,
            runSpacing: WmSize.xs,
            children: [
              for (final (i, item) in state.checks.indexed)
                _CheckChip(
                  label: item.label,
                  done:
                      state.phase == LivenessPhase.passed || i < state.current,
                  now:
                      state.phase == LivenessPhase.running &&
                      i == state.current,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CheckChip extends StatelessWidget {
  const _CheckChip({
    required this.label,
    required this.done,
    required this.now,
  });

  final String label;
  final bool done;
  final bool now;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final (background, foreground) = done
        ? (_pass.withValues(alpha: 0.16), _passText)
        : now
        ? (tokens.warning, _cameraBackground)
        : (Colors.white.withValues(alpha: 0.1), _muted);
    return Semantics(
      label:
          '$label, ${done
              ? 'done'
              : now
              ? 'now'
              : 'to do'}',
      excludeSemantics: true,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: WmSize.sm),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (done) ...[
              Icon(Icons.check, size: 14, color: foreground),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: WmType.caption.copyWith(
                color: foreground,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A failed attempt, on this same screen.
class _FailurePanel extends StatelessWidget {
  const _FailurePanel({required this.state});

  final LivenessState state;

  static const List<String> _advice = [
    'Face a window or a lamp',
    'Keep your whole face inside the oval',
    'Take off sunglasses or a hat',
  ];

  @override
  Widget build(BuildContext context) {
    final check = state.failedCheck;
    final reason = switch (state.failure) {
      LivenessFailure.camera =>
        'The camera stopped before we could take a photo.',
      _ when check != null => 'The “${check.label}” check ran out of time.',
      _ => 'A check ran out of time.',
    };

    return Column(
      children: [
        const IllustrationImage(
          Illustration.livenessFailed,
          height: 120,
          brightness: Brightness.dark,
        ),
        const SizedBox(height: WmSize.lg),
        Semantics(
          header: true,
          child: Text(
            'We couldn’t confirm it’s you',
            textAlign: TextAlign.center,
            style: WmType.title.copyWith(color: Colors.white),
          ),
        ),
        const SizedBox(height: WmSize.xs),
        Text(
          reason,
          textAlign: TextAlign.center,
          style: WmType.body.copyWith(color: _muted),
        ),
        const SizedBox(height: WmSize.lg),
        for (final tip in _advice)
          Padding(
            padding: const EdgeInsets.only(bottom: WmSize.xs),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 20,
                  color: _passText,
                ),
                const SizedBox(width: WmSize.xs),
                Expanded(
                  child: Text(
                    tip,
                    style: WmType.body.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: WmSize.xs),
        Text(
          'Try again shows the checks in a new order.',
          textAlign: TextAlign.center,
          style: WmType.caption.copyWith(color: _muted),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.state,
    required this.noCamera,
    required this.canStart,
    required this.onStart,
    required this.onTryAgain,
    required this.onTryLater,
    required this.onForceTimeout,
  });

  final LivenessState state;
  final bool noCamera;
  final bool canStart;
  final VoidCallback onStart;
  final VoidCallback onTryAgain;
  final VoidCallback onTryLater;

  /// Debug builds only: lets a reviewer see the failure path.
  final VoidCallback? onForceTimeout;

  static final ButtonStyle _primary = FilledButton.styleFrom(
    backgroundColor: _mint,
    foregroundColor: _onMint,
    minimumSize: const Size.fromHeight(56),
  );

  static final ButtonStyle _quiet = TextButton.styleFrom(
    foregroundColor: Colors.white,
    minimumSize: const Size.fromHeight(44),
  );

  @override
  Widget build(BuildContext context) {
    final onForceTimeout = this.onForceTimeout;
    final List<Widget> children = switch (state.phase) {
      LivenessPhase.idle => [
        FilledButton(
          style: _primary,
          onPressed: canStart ? onStart : null,
          child: Text(noCamera ? 'Simulate checks' : 'Start'),
        ),
      ],
      LivenessPhase.running => [
        if (onForceTimeout != null && !state.capturing)
          TextButton(
            style: _quiet,
            onPressed: onForceTimeout,
            child: const Text('Debug: let this check time out'),
          ),
      ],
      LivenessPhase.failed => [
        FilledButton(
          style: _primary,
          onPressed: onTryAgain,
          child: const Text('Try again'),
        ),
        const SizedBox(height: WmSize.xs),
        TextButton(
          style: _quiet,
          onPressed: onTryLater,
          child: const Text('Try later'),
        ),
      ],
      LivenessPhase.passed => [],
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        WmSize.lg,
        WmSize.xs,
        WmSize.lg,
        WmSize.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
