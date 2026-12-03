import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models/bell_event.dart';
import 'models/lesson.dart';
import 'models/timetable.dart';
import 'services/app_clock.dart';
import 'services/notify_service.dart';
import 'services/ntp_service.dart';
import 'services/scheduler_service.dart';
import 'services/app_logger.dart';
import 'services/startup_service.dart';
import 'services/storage_service.dart';
import 'services/tts_service.dart';
import 'utils/time_utils.dart';

/// 全局状态：当前课表、运行状态、下一次铃声与业务操作。
class AppState extends ChangeNotifier {
  AppState(this._storage);

  final StorageService _storage;
  final SchedulerService _scheduler = SchedulerService();

  List<Timetable> _timetables = <Timetable>[];
  String? _currentTimetableId;
  bool _running = false;
  bool _skipWeekend = true;
  bool _bellEnabled = true;
  bool _soundEnabled = true;
  bool _launchAtStartupEnabled = false;
  bool _timeSyncEnabled = false;
  String _ntpServer = 'ntp.aliyun.com';
  TimeSyncResult? _lastTimeSync;
  final Set<String> _holidays = <String>{};

  DateTime _now = AppClock.now();
  Timer? _clockTimer;

  BellEvent? _lastFiredEvent;
  DateTime? _lastFiredAt;
  bool _lastFiredWasCatchUp = false;

  List<Timetable> get timetables => List.unmodifiable(_timetables);
  String? get currentTimetableId => _currentTimetableId;
  bool get isRunning => _running;
  bool get skipWeekend => _skipWeekend;
  bool get bellEnabled => _bellEnabled;
  bool get soundEnabled => _soundEnabled;
  bool get launchAtStartupEnabled => _launchAtStartupEnabled;
  bool get timeSyncEnabled => _timeSyncEnabled;
  String get ntpServer => _ntpServer;
  TimeSyncResult? get lastTimeSync => _lastTimeSync;
  Set<String> get holidays => Set.unmodifiable(_holidays);
  DateTime get now => _now;
  BellEvent? get lastFiredEvent => _lastFiredEvent;
  DateTime? get lastFiredAt => _lastFiredAt;
  bool get lastFiredWasCatchUp => _lastFiredWasCatchUp;

  Timetable? get currentTimetable {
    final id = _currentTimetableId;
    if (id == null) return null;
    for (final timetable in _timetables) {
      if (timetable.id == id) return timetable;
    }
    return null;
  }

  Timetable? get defaultTimetable {
    for (final timetable in _timetables) {
      if (timetable.isDefault) return timetable;
    }
    return _timetables.isNotEmpty ? _timetables.first : null;
  }

  /// 今日（按当前星期 + 单双周）应触发的所有铃声
  List<BellEvent> get currentEvents =>
      currentTimetable?.eventsOf(AppClock.now()) ?? const [];

  Future<void> init() async {
    _timetables = _storage.loadTimetables();
    _skipWeekend = _storage.getBool('skipWeekend', fallback: true);
    _bellEnabled = _storage.getBool('bellEnabled', fallback: true);
    _soundEnabled = _storage.getBool('soundEnabled', fallback: true);
    _timeSyncEnabled = _storage.getBool('timeSyncEnabled', fallback: false);
    _ntpServer = _storage.getString('ntpServer', fallback: 'ntp.aliyun.com');
    _holidays.addAll(_storage.getStringList('holidays'));
    _launchAtStartupEnabled = await StartupService.isEnabled();

    final stored = _storage.currentTimetableId;
    _currentTimetableId = _resolveCurrentId(stored);

    // 启动时按需做 NTP 时间同步（失败不影响启动）。
    if (_timeSyncEnabled) {
      await syncTimeNow();
    }
    _now = AppClock.now();

    _scheduler.timetableProvider = () => currentTimetable;
    _scheduler.isRunning = () => _running;
    _scheduler.shouldSkipToday = () => shouldSkipDate(AppClock.now());
    _scheduler.onFire = _handleFire;

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = AppClock.now();
      if (_now.second % 30 == 0) {
        AppLogger.log(
          'heartbeat',
          'alive ${formatClock(_now)} running=$_running '
              'timetable=${currentTimetable?.name}',
        );
      }
      notifyListeners();
    });

    _running = true;
    _scheduler.start();
    notifyListeners();
  }

  String? _resolveCurrentId(String? stored) {
    if (stored != null && _timetables.any((t) => t.id == stored)) {
      return stored;
    }
    final fallback = defaultTimetable;
    return fallback?.id;
  }

  bool shouldSkipDate(DateTime day) {
    if (_skipWeekend && day.weekday >= DateTime.saturday) return true;
    return _holidays.contains(dateKey(day));
  }

  // ---------------------------------------------------------------------------
  // 运行控制
  // ---------------------------------------------------------------------------

  void startBells() {
    if (_running) return;
    _running = true;
    _scheduler.reset();
    _scheduler.start();
    notifyListeners();
  }

  void stopBells() {
    if (!_running) return;
    _running = false;
    _scheduler.stop();
    notifyListeners();
  }

  void toggleBells() {
    if (_running) {
      stopBells();
    } else {
      startBells();
    }
  }

  Future<void> testVoice() => TtsService.test();

  Future<void> testBell() => TtsService.playBell();

  Future<void> setBellEnabled(bool value) async {
    _bellEnabled = value;
    await _storage.setBool('bellEnabled', value);
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    await _storage.setBool('soundEnabled', value);
    notifyListeners();
  }

  Future<void> setSkipWeekend(bool value) async {
    _skipWeekend = value;
    await _storage.setBool('skipWeekend', value);
    notifyListeners();
  }

  Future<void> setLaunchAtStartup(bool value) async {
    final result = await StartupService.setEnabled(value);
    _launchAtStartupEnabled = result;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 时间同步（NTP）
  // ---------------------------------------------------------------------------

  Future<void> setTimeSyncEnabled(bool value) async {
    _timeSyncEnabled = value;
    await _storage.setBool('timeSyncEnabled', value);
    if (value) {
      await syncTimeNow();
    } else {
      AppClock.reset();
      _lastTimeSync = null;
      _now = AppClock.now();
      notifyListeners();
    }
  }

  Future<void> setNtpServer(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed == _ntpServer) return;
    _ntpServer = trimmed;
    await _storage.setString('ntpServer', trimmed);
    notifyListeners();
  }

  /// 立即按当前 NTP 服务器同步一次，结果写入 [lastTimeSync]。
  Future<TimeSyncResult> syncTimeNow() async {
    final result = await TimeSyncService.sync(_ntpServer);
    _lastTimeSync = result;
    _now = AppClock.now();
    notifyListeners();
    return result;
  }

  // ---------------------------------------------------------------------------
  // 课表管理
  // ---------------------------------------------------------------------------

  Future<void> selectTimetable(String id) async {
    if (!_timetables.any((t) => t.id == id)) return;
    _currentTimetableId = id;
    await _storage.setCurrentTimetableId(id);
    notifyListeners();
  }

  Future<Timetable> addTimetable(String name) async {
    final timetable = Timetable(
      id: 'tb-${AppClock.now().microsecondsSinceEpoch}',
      name: name.trim().isEmpty ? '新课表' : name.trim(),
      lessons: <Lesson>[],
      isDefault: _timetables.isEmpty,
      defaultDuration: 40,
      firstWeekStart: _mondayOfThisWeek(),
      sortOrder: _timetables.length,
    );
    _timetables.add(timetable);
    await _storage.saveTimetable(timetable);
    if (_currentTimetableId == null) {
      _currentTimetableId = timetable.id;
      await _storage.setCurrentTimetableId(timetable.id);
    }
    notifyListeners();
    return timetable;
  }

  DateTime _mondayOfThisWeek() {
    final now = AppClock.now();
    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
  }

  Future<void> renameTimetable(Timetable timetable, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    timetable.name = trimmed;
    await _storage.saveTimetable(timetable);
    notifyListeners();
  }

  Future<void> reorderTimetable(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _timetables.length) return;
    var target = newIndex;
    if (target > oldIndex) target -= 1;
    if (target < 0) target = 0;
    if (target >= _timetables.length) target = _timetables.length - 1;
    if (target == oldIndex) return;
    final moved = _timetables.removeAt(oldIndex);
    _timetables.insert(target, moved);
    for (var i = 0; i < _timetables.length; i++) {
      _timetables[i].sortOrder = i;
      await _storage.saveTimetable(_timetables[i]);
    }
    notifyListeners();
  }

  Future<void> setDefaultTimetable(Timetable timetable) async {
    for (final item in _timetables) {
      final shouldBeDefault = item.id == timetable.id;
      if (item.isDefault != shouldBeDefault) {
        item.isDefault = shouldBeDefault;
        await _storage.saveTimetable(item);
      }
    }
    notifyListeners();
  }

  Future<void> deleteTimetable(Timetable timetable) async {
    _timetables.removeWhere((t) => t.id == timetable.id);
    await _storage.deleteTimetable(timetable.id);
    if (_currentTimetableId == timetable.id) {
      _currentTimetableId = defaultTimetable?.id;
      await _storage.setCurrentTimetableId(_currentTimetableId);
    }
    if (timetable.isDefault && _timetables.isNotEmpty) {
      await setDefaultTimetable(_timetables.first);
    }
    notifyListeners();
  }

  Future<void> setDefaultDuration(Timetable timetable, int minutes) async {
    timetable.defaultDuration = minutes.clamp(1, 600);
    await _storage.saveTimetable(timetable);
    notifyListeners();
  }

  Future<void> setFirstWeekStart(Timetable timetable, DateTime? monday) async {
    timetable.firstWeekStart =
        monday == null ? null : DateTime(monday.year, monday.month, monday.day);
    await _storage.saveTimetable(timetable);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 课程管理
  // ---------------------------------------------------------------------------

  Future<void> addLesson(Timetable timetable, Lesson lesson) async {
    timetable.lessons.add(lesson);
    await _storage.saveTimetable(timetable);
    _scheduler.reset();
    notifyListeners();
  }

  Future<void> updateLesson(Timetable timetable, Lesson lesson) async {
    final index = timetable.lessons.indexWhere((l) => l.id == lesson.id);
    if (index >= 0) {
      timetable.lessons[index] = lesson;
    } else {
      timetable.lessons.add(lesson);
    }
    await _storage.saveTimetable(timetable);
    _scheduler.reset();
    notifyListeners();
  }

  Future<void> deleteLesson(Timetable timetable, Lesson lesson) async {
    timetable.lessons.removeWhere((l) => l.id == lesson.id);
    await _storage.saveTimetable(timetable);
    notifyListeners();
  }

  Future<void> toggleLesson(Timetable timetable, Lesson lesson) async {
    lesson.enabled = !lesson.enabled;
    await _storage.saveTimetable(timetable);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 节假日（预留配置）
  // ---------------------------------------------------------------------------

  Future<void> addHoliday(DateTime date) async {
    _holidays.add(dateKey(date));
    await _storage.setStringList('holidays', _holidays.toList()..sort());
    notifyListeners();
  }

  Future<void> removeHoliday(String date) async {
    _holidays.remove(date);
    await _storage.setStringList('holidays', _holidays.toList()..sort());
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 铃声计算
  // ---------------------------------------------------------------------------

  DateTime? get nextFireAt {
    final timetable = currentTimetable;
    if (timetable == null) return null;
    return nextOccurrence(
      timetable: timetable,
      now: AppClock.now(),
      skipWeekend: _skipWeekend,
      skippedDates: _holidays,
    );
  }

  BellEvent? get nextEvent {
    final at = nextFireAt;
    final timetable = currentTimetable;
    if (at == null || timetable == null) return null;
    final events = timetable.eventsOf(at);
    final time = formatHourMinute(at);
    for (final event in events) {
      if (event.time == time) return event;
    }
    return null;
  }

  Duration? get timeToNext {
    final at = nextFireAt;
    if (at == null) return null;
    final remain = at.difference(AppClock.now());
    return remain.isNegative ? Duration.zero : remain;
  }

  bool get isTodaySkipped => shouldSkipDate(AppClock.now());

  // ---------------------------------------------------------------------------

  Future<void> _handleFire(BellEvent event, {required bool catchUp}) async {
    _lastFiredEvent = event;
    _lastFiredAt = AppClock.now();
    _lastFiredWasCatchUp = catchUp;
    notifyListeners();

    final prefix = catchUp ? '（补发提醒）' : '';
    await NotifyService.show('$prefix${event.message}', event.ttsText);
    if (_bellEnabled) {
      await TtsService.playBell(wait: true);
    }
    if (_soundEnabled) {
      await TtsService.speak(event.ttsText, fallbackToBell: false);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _scheduler.stop();
    super.dispose();
  }
}