import 'package:material_ui/material_ui.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../bloc/camera_permission_cubit.dart';

/// What a camera box shows when the camera can't be used yet: why, and what
/// to do about it. Used by Your document (back camera) and Liveness (front
/// camera), so both explain camera access the same way.
class CameraAccessPanel extends StatelessWidget {
  const CameraAccessPanel({
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
    this.action,
    this.caption,
    super.key,
  });

  /// The panel for [access], or null when there's nothing to explain
  /// (still checking, or allowed).
  ///
  /// - [purpose] finishes "Wiremit uses the camera only to ...".
  /// - [alternative] is the way round the camera, if this screen has one,
  ///   such as "You can also upload a file."
  /// - [noCamera] is the help line and button for a device with no camera.
  static CameraAccessPanel? forState(
    CameraPermissionState access, {
    required String purpose,
    required VoidCallback onAllow,
    required VoidCallback onOpenSettings,
    String? alternative,
    String noCameraHelp = '',
    (String, VoidCallback)? noCameraAction,
  }) {
    final extra = alternative == null ? '' : ' $alternative';
    return switch (access) {
      CameraPermissionState.unknown || CameraPermissionState.granted => null,
      CameraPermissionState.notAsked => CameraAccessPanel(
        icon: Icons.photo_camera_outlined,
        tone: CameraAccessTone.primary,
        title: 'Allow camera access',
        message:
            'Wiremit uses the camera only to $purpose. '
            'Photos are encrypted and deleted after review.',
        action: ('Allow camera', onAllow),
        caption: 'Your phone asks you next.',
      ),
      CameraPermissionState.denied => CameraAccessPanel(
        icon: Icons.no_photography_outlined,
        tone: CameraAccessTone.problem,
        title: 'Camera access is off',
        message: 'Wiremit needs the camera to $purpose.$extra',
        action: ('Ask again', onAllow),
      ),
      CameraPermissionState.permanentlyDenied => CameraAccessPanel(
        icon: Icons.no_photography_outlined,
        tone: CameraAccessTone.problem,
        title: 'Camera access is off',
        message:
            'Turn on Camera for Wiremit in Settings, then come back here.$extra',
        action: ('Open Settings', onOpenSettings),
      ),
      CameraPermissionState.restricted => CameraAccessPanel(
        icon: Icons.lock_outline,
        tone: CameraAccessTone.neutral,
        title: 'The camera is blocked',
        message:
            'Parental controls or a work profile block the camera on this '
            'phone.$extra',
      ),
      CameraPermissionState.noCamera => CameraAccessPanel(
        icon: Icons.no_photography_outlined,
        tone: CameraAccessTone.neutral,
        title: 'No camera on this device',
        message: 'This happens on simulators and computers. $noCameraHelp'
            .trim(),
        action: noCameraAction,
      ),
    };
  }

  final IconData icon;
  final CameraAccessTone tone;
  final String title;
  final String message;

  /// The button's label and what it does.
  final (String, VoidCallback)? action;

  final String? caption;

  @override
  Widget build(BuildContext context) {
    final tokens = WmTokens.of(context);
    final (background, foreground) = switch (tone) {
      CameraAccessTone.primary => (tokens.primaryTint, tokens.primaryText),
      CameraAccessTone.problem => (tokens.errorTint, tokens.errorText),
      CameraAccessTone.neutral => (tokens.surfaceMuted, tokens.textSecondary),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: background, shape: BoxShape.circle),
          child: Icon(icon, color: foreground),
        ),
        const SizedBox(height: WmSize.xs),
        Text(
          title,
          textAlign: TextAlign.center,
          style: WmType.title.copyWith(color: tokens.text),
        ),
        const SizedBox(height: WmSize.xxs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: WmType.body.copyWith(color: tokens.text),
        ),
        if (action case (final label, final onPressed)) ...[
          const SizedBox(height: WmSize.sm),
          FilledButton(onPressed: onPressed, child: Text(label)),
        ],
        if (caption case final text?) ...[
          const SizedBox(height: WmSize.xs),
          Text(
            text,
            textAlign: TextAlign.center,
            style: WmType.caption.copyWith(color: tokens.text),
          ),
        ],
      ],
    );
  }
}

enum CameraAccessTone { primary, problem, neutral }
