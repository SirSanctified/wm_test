import 'package:permission_handler/permission_handler.dart';

/// Camera access, in the app's own words rather than the plugin's.
enum CameraAccess { granted, denied, permanentlyDenied, restricted }

/// Screens and cubits depend on this, not on permission_handler, so tests
/// and the simulator can pass a fake.
abstract interface class PermissionService {
  Future<CameraAccess> cameraStatus();

  /// Shows the system prompt if the person hasn't answered yet.
  Future<CameraAccess> requestCamera();

  /// For "Camera access is off": opens this app's page in Settings.
  Future<bool> openSettings();
}

class PermissionHandlerService implements PermissionService {
  const PermissionHandlerService();

  @override
  Future<CameraAccess> cameraStatus() async =>
      _toAccess(await Permission.camera.status);

  @override
  Future<CameraAccess> requestCamera() async =>
      _toAccess(await Permission.camera.request());

  @override
  Future<bool> openSettings() => openAppSettings();

  static CameraAccess _toAccess(PermissionStatus status) {
    if (status.isGranted || status.isLimited) return CameraAccess.granted;
    if (status.isPermanentlyDenied) return CameraAccess.permanentlyDenied;
    if (status.isRestricted) return CameraAccess.restricted;
    return CameraAccess.denied;
  }
}
