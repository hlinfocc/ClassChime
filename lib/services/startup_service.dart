import 'dart:io';

import 'package:launch_at_startup/launch_at_startup.dart';

/// 开机自启（写入 HKCU\...\Run，无需管理员权限）。
class StartupService {
  static bool _configured = false;

  static void _ensureSetup() {
    if (_configured) return;
    launchAtStartup.setup(
      appName: 'ClassChime',
      appPath: Platform.resolvedExecutable,
    );
    _configured = true;
  }

  static Future<bool> isEnabled() async {
    try {
      _ensureSetup();
      return await launchAtStartup.isEnabled();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> setEnabled(bool enabled) async {
    try {
      _ensureSetup();
      if (enabled) {
        await launchAtStartup.enable();
      } else {
        await launchAtStartup.disable();
      }
      return await launchAtStartup.isEnabled();
    } catch (_) {
      return false;
    }
  }
}