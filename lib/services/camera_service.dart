import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

/// Whether this device has a camera at all. Emulators and some desktops
/// don't, and the KYC flow then offers the No camera screen.
abstract interface class CameraService {
  Future<bool> hasCamera();
}

class PluginCameraService implements CameraService {
  const PluginCameraService();

  @override
  Future<bool> hasCamera() async {
    try {
      return (await availableCameras()).isNotEmpty;
    } on CameraException {
      return false; // the platform couldn't list its cameras
    } on MissingPluginException {
      return false; // no camera plugin for this platform, such as Linux
    }
  }
}
