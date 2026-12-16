import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The phone and system, for Profile's "Running on" line.
@immutable
final class DeviceInfo {
  const DeviceInfo({
    required this.os,
    this.model,
    this.osVersion,
    this.appVersion,
  });

  /// "Pixel 8", "iPhone". Null when the platform side isn't there.
  final String? model;

  /// "Android", "iOS".
  final String os;

  /// "15", "18.2".
  final String? osVersion;

  /// "0.1.0", from the app's own build settings.
  final String? appVersion;

  /// "Google Pixel 8 · Android 15", "iPhone · iOS 18.2", or just "Android".
  String get runningOn => [
    ?model,
    if (osVersion case final version?) '$os $version' else os,
  ].join(' · ');

  @override
  bool operator ==(Object other) =>
      other is DeviceInfo &&
      other.model == model &&
      other.os == os &&
      other.osVersion == osVersion &&
      other.appVersion == appVersion;

  @override
  int get hashCode => Object.hash(model, os, osVersion, appVersion);
}

/// Screens depend on this, so tests can pass a fake.
abstract interface class PlatformInfo {
  Future<DeviceInfo> describe();
}

/// Asks the app's own platform channel, wm_test/platform_info: Kotlin in
/// MainActivity and Swift in AppDelegate answer "describe" with the model,
/// system and app version. device_info_plus isn't on the allowed list, and
/// this is the channel the brief's stretch goal asks for.
///
/// Where the channel isn't there (web, desktop, a test), it falls back to
/// what Dart itself knows.
class ChannelPlatformInfo implements PlatformInfo {
  const ChannelPlatformInfo([
    this._channel = const MethodChannel('wm_test/platform_info'),
  ]);

  final MethodChannel _channel;

  @override
  Future<DeviceInfo> describe() async {
    if (kIsWeb) return const DeviceInfo(os: 'Web');
    try {
      final answer = await _channel.invokeMapMethod<String, Object?>(
        'describe',
      );
      if (answer case {
        'model': final String model,
        'os': final String os,
        'osVersion': final String osVersion,
      }) {
        return DeviceInfo(
          model: model,
          os: os,
          osVersion: osVersion,
          appVersion: answer['appVersion'] as String?,
        );
      }
    } on MissingPluginException {
      // No native side on this platform: fall back below.
    } on PlatformException {
      // The native side failed: fall back below.
    }
    return _fromDart();
  }

  /// dart:io's version string is "Version 18.2 (Build 22C152)" on Apple
  /// systems. On Android it's the Linux kernel's, which means nothing to a
  /// person, so it's left out there.
  static DeviceInfo _fromDart() {
    final os = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iOS',
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Fuchsia',
    };
    final apple = RegExp(r'Version ([\d.]+)')
        .firstMatch(Platform.operatingSystemVersion);
    return DeviceInfo(os: os, osVersion: apple?.group(1));
  }
}
