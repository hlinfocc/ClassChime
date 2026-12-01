import 'dart:io';

import 'package:path/path.dart' as p;

/// 统一管理应用数据目录。
///
/// 默认使用「程序目录/data」，整包复制即可携带数据迁移；
/// 若程序目录不可写（例如安装在 Program Files），回退到
/// 当前用户漫游目录，保证程序仍可正常运行。
class AppPaths {
  AppPaths._();

  static Directory? _dataDir;

  static Directory get dataDir => _dataDir ??= resolveDataDir();

  static String get dataDirPath => dataDir.path;

  static Directory get storageDir => Directory(p.join(dataDir.path, 'storage'));

  static Directory get logsDir => Directory(p.join(dataDir.path, 'logs'));

  static Future<Directory> ensureStorageDir() async {
    final dir = storageDir;
    await dir.create(recursive: true);
    return dir;
  }

  static Future<Directory> ensureLogsDir() async {
    final dir = logsDir;
    await dir.create(recursive: true);
    return dir;
  }

  static Directory resolveDataDir({File? executable}) {
    final exe = executable ?? File(Platform.resolvedExecutable);
    final portable = Directory(p.join(exe.parent.path, 'data'));
    if (_isWritable(portable)) return portable;

    final appData = Platform.environment['APPDATA'];
    if (appData != null && appData.isNotEmpty) {
      final roaming = Directory(p.join(appData, 'ClassChime', 'data'));
      if (_isWritable(roaming)) return roaming;
    }

    final fallback = Directory(
      p.join(Directory.systemTemp.path, 'classchime-data'),
    );
    try {
      fallback.createSync(recursive: true);
    } catch (_) {}
    return fallback;
  }

  static bool _isWritable(Directory dir) {
    try {
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final probe = File(p.join(dir.path, '.write_probe'));
      probe.writeAsStringSync('ok', flush: true);
      probe.deleteSync();
      return true;
    } catch (_) {
      return false;
    }
  }
}