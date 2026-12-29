import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import '../config/app_config.dart';

/// Manages OneSignal 5.x push initialization, permission prompting, and
/// external player-tag binding. Safely no-ops in tests or non-Android builds.
class PushService {
  PushService._();

  static final PushService instance = PushService._();
  bool _initialized = false;
  void Function(String route)? _onNotificationRoute;

  bool get isConfigured => StarrAppConfig.hasOneSignal;
  bool get isInitialized => _initialized;

  Future<void> initialize({void Function(String route)? onRoute}) async {
    _onNotificationRoute = onRoute;
    if (_initialized || kIsWeb || !Platform.isAndroid || !isConfigured) {
      return;
    }
    try {
      OneSignal.Debug.setLogLevel(OSLogLevel.none);
      OneSignal.initialize(StarrAppConfig.oneSignalAppId.trim());
      OneSignal.Notifications.addClickListener((event) {
        final data = event.notification.additionalData;
        final route = data?['route']?.toString() ?? 'news';
        _onNotificationRoute?.call(route);
      });
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  Future<bool> requestPermissionGracefully() async {
    if (!_initialized || kIsWeb || !Platform.isAndroid) return false;
    try {
      return await OneSignal.Notifications.requestPermission(true);
    } catch (_) {
      return false;
    }
  }

  bool get hasPermission {
    if (!_initialized || kIsWeb || !Platform.isAndroid) return false;
    try {
      return OneSignal.Notifications.permission;
    } catch (_) {
      return false;
    }
  }

  Future<void> bindPlayerTag(String normalizedTag) async {
    if (!_initialized || normalizedTag.trim().isEmpty) return;
    try {
      final clean = normalizedTag.replaceAll('#', '').trim().toUpperCase();
      await OneSignal.login(clean);
      await OneSignal.User.addTagWithKey('player_tag', clean);
    } catch (_) {
      // Never block account entry on push binding.
    }
  }

  Future<void> unbindPlayer() async {
    if (!_initialized) return;
    try {
      await OneSignal.logout();
    } catch (_) {}
  }

  Future<void> setOptIn(bool enabled) async {
    if (!_initialized) return;
    try {
      if (enabled) {
        await requestPermissionGracefully();
        await OneSignal.User.pushSubscription.optIn();
      } else {
        await OneSignal.User.pushSubscription.optOut();
      }
    } catch (_) {}
  }
}
