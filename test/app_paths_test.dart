import 'dart:io';

import 'package:class_chime/services/app_paths.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('数据目录使用程序目录下的 data，并自动创建', () {
    final root = Directory.systemTemp.createTempSync('classchime_paths_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    final appDir = Directory(p.join(root.path, 'app'));
    appDir.createSync(recursive: true);
    final executable = File(p.join(appDir.path, 'class_chime.exe'));

    final dataDir = AppPaths.resolveDataDir(executable: executable);

    expect(p.equals(dataDir.path, p.join(appDir.path, 'data')), isTrue);
    expect(dataDir.existsSync(), isTrue);
    expect(
      File(p.join(dataDir.path, '.write_probe')).existsSync(),
      isFalse,
    );
  });
}