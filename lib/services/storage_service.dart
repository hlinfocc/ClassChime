import 'dart:io';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/hive_adapters.dart';
import '../models/lesson.dart';
import '../models/timetable.dart';
import 'app_logger.dart';
import 'app_paths.dart';

/// 基于 Hive 的本地持久化服务，完全离线可用。
class StorageService {
  StorageService._(this._timetableBox, this._settingsBox);

  static const String _timetablesBoxName = 'timetables';
  static const String _settingsBoxName = 'settings';

  final Box<Timetable> _timetableBox;
  final Box _settingsBox;

  /// 当前数据落盘目录，供界面展示。
  static String get dataDirectory => AppPaths.storageDir.path;

  static const List<String> _boxFiles = <String>[
    'timetables.hive',
    'settings.hive',
  ];

  static Future<StorageService> init() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final dir = await AppPaths.ensureStorageDir();
      await _migrateLegacyData(dir);
      Hive.init(dir.path);
      AppLogger.log('storage', 'init at ${dir.path}');
    } else {
      await Hive.initFlutter();
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(TimetableAdapter());
    }
    final timetableBox = await Hive.openBox<Timetable>(_timetablesBoxName);
    final settingsBox = await Hive.openBox(_settingsBoxName);
    final service = StorageService._(timetableBox, settingsBox);
    await service._migrateSchema();
    await service._seedIfNeeded();
    return service;
  }

  /// 课表结构升级：从 v1（单一时间点列表）迁移到 v2（周课表 + 单双周）。
  /// 旧数据无法逐条映射，按用户确认的「清空重建示例」策略处理。
  Future<void> _migrateSchema() async {
    const currentVersion = 2;
    final stored = (_settingsBox.get('schemaVersion') as int?) ?? 1;
    if (stored >= currentVersion) return;
    AppLogger.log('storage', 'migrate schema v$stored -> v$currentVersion');
    await _timetableBox.clear();
    await _settingsBox.delete('currentTimetableId');
    await _settingsBox.put('schemaVersion', currentVersion);
  }

  List<Timetable> loadTimetables() {
    final list = _timetableBox.values.toList();
    list.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      if (byOrder != 0) return byOrder;
      return a.name.compareTo(b.name);
    });
    return list;
  }

  Future<void> saveTimetable(Timetable timetable) =>
      _timetableBox.put(timetable.id, timetable);

  Future<void> deleteTimetable(String id) => _timetableBox.delete(id);

  String? get currentTimetableId => _settingsBox.get('currentTimetableId');

  Future<void> setCurrentTimetableId(String? id) async {
    if (id == null) {
      await _settingsBox.delete('currentTimetableId');
    } else {
      await _settingsBox.put('currentTimetableId', id);
    }
  }

  bool getBool(String key, {bool fallback = false}) =>
      (_settingsBox.get(key) as bool?) ?? fallback;

  Future<void> setBool(String key, bool value) => _settingsBox.put(key, value);

  String getString(String key, {String fallback = ''}) =>
      (_settingsBox.get(key) as String?) ?? fallback;

  Future<void> setString(String key, String value) =>
      _settingsBox.put(key, value);

  List<String> getStringList(String key) {
    final raw = _settingsBox.get(key);
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return <String>[];
  }

  Future<void> setStringList(String key, List<String> value) =>
      _settingsBox.put(key, value);

  /// 首次切换到程序目录存储时，自动接管旧版用户目录中的数据。
  static Future<void> _migrateLegacyData(Directory target) async {
    try {
      final hasData = _boxFiles.any(
        (name) => File(p.join(target.path, name)).existsSync(),
      );
      if (hasData) return;

      final legacy = await _findLegacyDir();
      if (legacy == null) return;

      for (final name in _boxFiles) {
        final source = File(p.join(legacy.path, name));
        if (source.existsSync()) {
          await source.copy(p.join(target.path, name));
        }
      }
      AppLogger.log('storage', 'migrated legacy data from ${legacy.path}');
    } catch (error) {
      AppLogger.log('storage', 'legacy migration failed: $error');
    }
  }

  static Future<Directory?> _findLegacyDir() async {
    final candidates = <Directory>[];
    try {
      final support = await getApplicationSupportDirectory();
      candidates.add(support);
      candidates.add(Directory(p.join(support.parent.path, 'ClassChime')));
      candidates.add(Directory(p.join(support.parent.path, 'class_chime')));
    } catch (_) {}

    final appData = Platform.environment['APPDATA'];
    if (appData != null && appData.isNotEmpty) {
      final company = Directory(p.join(appData, 'com.classchime'));
      if (company.existsSync()) {
        for (final entity in company.listSync()) {
          if (entity is Directory) candidates.add(entity);
        }
      }
    }

    final withData = candidates.where(_hasBoxFiles).toList();
    if (withData.isEmpty) return null;
    withData.sort((a, b) => _lastModified(b).compareTo(_lastModified(a)));
    return withData.first;
  }

  static bool _hasBoxFiles(Directory dir) => _boxFiles.any(
        (name) => File(p.join(dir.path, name)).existsSync(),
      );

  static DateTime _lastModified(Directory dir) {
    var latest = DateTime.fromMillisecondsSinceEpoch(0);
    for (final name in _boxFiles) {
      try {
        final file = File(p.join(dir.path, name));
        if (!file.existsSync()) continue;
        final modified = file.statSync().modified;
        if (modified.isAfter(latest)) latest = modified;
      } catch (_) {}
    }
    return latest;
  }

  Future<void> _seedIfNeeded() async {
    if (_timetableBox.isNotEmpty) return;
    final sample = Timetable(
      id: 'default-week',
      name: '标准周课表',
      isDefault: true,
      defaultDuration: 40,
      firstWeekStart: _mondayOfThisWeek(),
      lessons: _buildSampleLessons(),
    );
    await _timetableBox.put(sample.id, sample);
    await _settingsBox.put('currentTimetableId', sample.id);
  }

  DateTime _mondayOfThisWeek() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
  }

  /// 示例：周一~周五，每天 4 节课，单双周全周
  List<Lesson> _buildSampleLessons() {
    final list = <Lesson>[];
    void add(int weekday, int index, String start) {
      list.add(Lesson(
        id: 'sample-$weekday-$index',
        weekday: weekday,
        index: index,
        startTime: start,
        parity: WeekParity.both,
      ));
    }

    for (var w = 1; w <= 5; w++) {
      add(w, 1, '08:20');
      add(w, 2, '09:10');
      add(w, 3, '10:10');
      add(w, 4, '11:00');
      add(w, 5, '14:00');
      add(w, 6, '14:50');
      add(w, 7, '15:40');
      add(w, 8, '16:30');
    }
    return list;
  }
}