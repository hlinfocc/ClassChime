import 'dart:io';

import 'package:local_notifier/local_notifier.dart';

import 'app_logger.dart';

/// Windows 原生 Toast 通知服务。
class NotifyService {
  static bool _ready = false;

  static Future<void> init() async {
    if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) return;
    try {
      await localNotifier.setup(
        appName: 'ClassChime',
        shortcutPolicy: ShortcutPolicy.requireCreate,
      );
      _ready = true;
    } catch (error) {
      AppLogger.log('notify', 'setup with shortcut failed: $error');
      try {
        await localNotifier.setup(
          appName: 'ClassChime',
          shortcutPolicy: ShortcutPolicy.ignore,
        );
        _ready = true;
      } catch (fallbackError) {
        _ready = false;
        AppLogger.log('notify', 'setup failed: $fallbackError');
      }
    }
  }

  static Future<void> show(String title, String body) async {
    if (!_ready) return;
    try {
      final notification = LocalNotification(
        title: title,
        body: body,
      );
      await notification.show();
    } catch (_) {
      // 通知失败不影响打铃主流程
    }
  }
}