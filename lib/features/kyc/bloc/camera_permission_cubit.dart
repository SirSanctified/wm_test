import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../services/camera_service.dart';
import '../../../services/permission_service.dart';

/// Where camera access stands. Each value maps to one screen.
enum CameraPermissionState {
  unknown,

  /// No camera on this device: the No camera screen.
  noCamera,

  /// Not asked in this flow yet: Camera permission explains, then asks.
  /// Android can't tell "never asked" from "denied once" before asking.
  notAsked,

  granted,

  /// Denied once: Camera access off, with Ask again.
  denied,

  /// No more prompts: Camera access off, with Open Settings.
  permanentlyDenied,

  /// Parental controls or a work profile: Camera access off.
  restricted,
}

/// Camera access for the identity check. The methods return the state they
/// end in, so a screen can await one and then navigate.
class CameraPermissionCubit extends Cubit<CameraPermissionState> {
  CameraPermissionCubit({required this._permissions, required this._cameras})
    : super(CameraPermissionState.unknown);

  final PermissionService _permissions;
  final CameraService _cameras;

  /// Whether the system prompt has been shown in this flow.
  bool _asked = false;

  /// Set while the prompt is open, so a double tap asks once.
  bool _requesting = false;

  /// Is there a camera, and is it allowed? Also called on resume, after
  /// the person comes back from Settings.
  Future<CameraPermissionState> check() async {
    if (_requesting) return state;
    if (!await _cameras.hasCamera()) {
      return _emit(CameraPermissionState.noCamera);
    }
    final access = await _permissions.cameraStatus();
    return _emit(switch (access) {
      CameraAccess.denied when !_asked => CameraPermissionState.notAsked,
      _ => _fromAccess(access),
    });
  }

  /// Shows the system prompt. Only from a button, after explaining why.
  Future<CameraPermissionState> request() async {
    if (_requesting) return state;
    _requesting = true;
    try {
      final access = await _permissions.requestCamera();
      _asked = true;
      return _emit(_fromAccess(access));
    } finally {
      _requesting = false;
    }
  }

  Future<void> openSettings() => _permissions.openSettings();

  CameraPermissionState _fromAccess(CameraAccess access) => switch (access) {
    CameraAccess.granted => CameraPermissionState.granted,
    CameraAccess.denied => CameraPermissionState.denied,
    CameraAccess.permanentlyDenied => CameraPermissionState.permanentlyDenied,
    CameraAccess.restricted => CameraPermissionState.restricted,
  };

  /// Emits unless the flow closed while waiting on the platform.
  CameraPermissionState _emit(CameraPermissionState next) {
    if (!isClosed) emit(next);
    return next;
  }
}
