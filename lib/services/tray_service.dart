import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import 'app_logger.dart';

/// 系统托盘：驻留、菜单交互。
class TrayService with TrayListener {
  TrayService._();

  static final TrayService instance = TrayService._();

  VoidCallback? onShow;
  VoidCallback? onToggle;
  VoidCallback? onExit;

  bool _running = true;
  bool _initialized = false;

  String get _iconPath {
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = <String>[
      p.join(exeDir, 'data', 'flutter_assets', 'assets', 'tray_icon.ico'),
      p.join(exeDir, 'assets', 'tray_icon.ico'),
    ];
    for (final candidate in candidates) {
      if (File(candidate).existsSync()) return candidate;
    }
    return candidates.first;
  }

  Future<void> init({
    required VoidCallback onShow,
    required VoidCallback onToggle,
    required VoidCallback onExit,
    required bool running,
  }) async {
    this.onShow = onShow;
    this.onToggle = onToggle;
    this.onExit = onExit;
    _running = running;
    try {
      await trayManager.setIcon(_iconPath);
      await trayManager.setToolTip('课铃 ClassChime');
      await _rebuildMenu();
      trayManager.addListener(this);
      _initialized = true;
      AppLogger.log('tray', 'init ok, icon=$_iconPath');
    } catch (error) {
      _initialized = false;
      AppLogger.log('tray', 'init failed: $error');
    }
  }

  Future<void> updateRunning(bool running) async {
    if (_running == running) return;
    _running = running;
    if (!_initialized) return;
    try {
      await _rebuildMenu();
    } catch (_) {}
  }

  Future<void> _rebuildMenu() async {
    await trayManager.setContextMenu(
      Menu(
        items: [
          MenuItem(
            key: 'show',
            label: '显示主界面',
            onClick: (_) => onShow?.call(),
          ),
          MenuItem.separator(),
          MenuItem(
            key: 'toggle',
            label: _running ? '停止铃声' : '启动铃声',
            onClick: (_) => onToggle?.call(),
          ),
          MenuItem.separator(),
          MenuItem(
            key: 'exit',
            label: '退出课铃',
            onClick: (_) => onExit?.call(),
          ),
        ],
      ),
    );
  }

  @override
  void onTrayIconMouseDown() {
    onShow?.call();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  Future<void> destroy() async {
    if (!_initialized) return;
    try {
      trayManager.removeListener(this);
      await trayManager.destroy();
    } catch (_) {}
  }
}

/// 主窗口监听：点击关闭按钮时隐藏到托盘。
class AppWindowListener extends WindowListener {
  AppWindowListener({required this.onHide});
  final VoidCallback onHide;

  @override
  void onWindowClose() {
    onHide();
  }
}