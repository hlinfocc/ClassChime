import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'app_paths.dart';

/// 轻量运行日志：用于诊断启动阶段与后台异常，随数据一起保存在程序目录。
class AppLogger {
  AppLogger._();

  static File? _file;
  static bool _initialized = false;

  static String get logPath =>
      _file?.path ?? p.join(AppPaths.logsDir.path, 'classchime.log');

  static void init() {
    if (_initialized) return;
    _initialized = true;
    try {
      final dir = AppPaths.logsDir;
      dir.createSync(recursive: true);
      _file = File(p.join(dir.path, 'classchime.log'));
      _file!.writeAsStringSync(
        '===== ${DateTime.now().toIso8601String()} app start =====\n',
        mode: FileMode.write,
        flush: true,
      );
    } catch (_) {
      try {
        _file = File(p.join(Directory.systemTemp.path, 'classchime.log'));
        _file!.writeAsStringSync(
          '===== ${DateTime.now().toIso8601String()} app start =====\n',
          mode: FileMode.write,
          flush: true,
        );
      } catch (_) {
        _file = null;
      }
    }
  }

  static void log(String tag, String message) {
    final line = '${DateTime.now().toIso8601String()} [$tag] $message';
    debugPrint(line);
    try {
      _file?.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    } catch (_) {}
  }
}