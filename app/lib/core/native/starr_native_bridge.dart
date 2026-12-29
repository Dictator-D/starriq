import 'dart:io' show Platform;
import 'package:flutter/services.dart';

class OptimizedScreenshotResult {
  const OptimizedScreenshotResult({
    required this.base64,
    required this.mimeType,
    required this.byteSize,
    required this.maxEdge,
  });

  final String base64;
  final String mimeType;
  final int byteSize;
  final int maxEdge;
}

class DeviceTelemetry {
  const DeviceTelemetry({
    required this.sdkInt,
    required this.androidRelease,
    required this.manufacturer,
    required this.model,
    required this.currentRefreshRate,
    required this.maxRefreshRate,
    this.isXiaomiFamily = false,
  });

  final int sdkInt;
  final String androidRelease;
  final String manufacturer;
  final String model;
  final double currentRefreshRate;
  final double maxRefreshRate;
  final bool isXiaomiFamily;
}

/// Dart wrapper over Kotlin `StarrNativePlugin` (`com.hosseinhamidi.starriq/native`).
/// Safely degrades on non-Android platforms (tests, preview hosts).
class StarrNativeBridge {
  StarrNativeBridge._();

  static final StarrNativeBridge instance = StarrNativeBridge._();
  static const MethodChannel _channel =
      MethodChannel('com.hosseinhamidi.starriq/native');

  bool hapticsEnabled = true;

  Future<void> triggerHaptic(String style) async {
    if (!hapticsEnabled) return;
    try {
      if (Platform.isAndroid) {
        await _channel.invokeMethod<bool>('triggerHaptic', {'style': style});
      } else {
        await HapticFeedback.selectionClick();
      }
    } catch (_) {
      // Never block UI interactions on haptic channel failures.
    }
  }

  Future<double> enableHighRefreshRate() async {
    try {
      if (!Platform.isAndroid) return 60.0;
      final hz = await _channel.invokeMethod<double>('enableHighRefreshRate');
      return hz ?? 60.0;
    } catch (_) {
      return 60.0;
    }
  }

  Future<OptimizedScreenshotResult?> pickAndOptimizeScreenshot() async {
    try {
      final raw = await _channel
          .invokeMapMethod<String, dynamic>('pickAndOptimizeScreenshot');
      if (raw == null) return null;
      return OptimizedScreenshotResult(
        base64: (raw['base64'] as String?) ?? '',
        mimeType: (raw['mimeType'] as String?) ?? 'image/jpeg',
        byteSize: (raw['byteSize'] as num?)?.toInt() ?? 0,
        maxEdge: (raw['maxEdge'] as num?)?.toInt() ?? 1280,
      );
    } catch (_) {
      return null;
    }
  }

  Future<DeviceTelemetry?> getDeviceInfo() async {
    try {
      if (!Platform.isAndroid) return null;
      final raw =
          await _channel.invokeMapMethod<String, dynamic>('getDeviceInfo');
      if (raw == null) return null;
      final mfr = (raw['manufacturer'] as String?) ?? 'Android';
      final isXiaomi = (raw['isXiaomiFamily'] as bool?) ??
          ['xiaomi', 'redmi', 'poco'].any((k) => mfr.toLowerCase().contains(k));
      return DeviceTelemetry(
        sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
        androidRelease: (raw['androidRelease'] as String?) ?? 'Unknown',
        manufacturer: mfr,
        model: (raw['model'] as String?) ?? 'Device',
        currentRefreshRate:
            (raw['currentRefreshRate'] as num?)?.toDouble() ?? 60.0,
        maxRefreshRate: (raw['maxRefreshRate'] as num?)?.toDouble() ?? 60.0,
        isXiaomiFamily: isXiaomi,
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> showLocalAlert({
    required String title,
    required String body,
    String route = 'dashboard',
    int? id,
  }) async {
    try {
      if (!Platform.isAndroid) return false;
      final ok = await _channel.invokeMethod<bool>('showLocalAlert', {
        'title': title,
        'body': body,
        'route': route,
        if (id != null) 'id': id,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openNotificationSettings() async => _invokeSettings('openNotificationSettings');
  Future<bool> openBatteryOptimizationSettings() async => _invokeSettings('openBatteryOptimizationSettings');
  Future<bool> openAppDetailsSettings() async => _invokeSettings('openAppDetailsSettings');
  Future<bool> openXiaomiAutostartSettings() async => _invokeSettings('openXiaomiAutostartSettings');

  Future<bool> _invokeSettings(String method) async {
    try {
      if (!Platform.isAndroid) return false;
      final ok = await _channel.invokeMethod<bool>(method);
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
