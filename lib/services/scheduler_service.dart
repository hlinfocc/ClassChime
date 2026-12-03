import 'dart:async';

import '../models/bell_event.dart';
import '../models/timetable.dart';
import '../utils/time_utils.dart';
import 'app_clock.dart';

typedef BellFireCallback = void Function(BellEvent event, {required bool catchUp});

/// 核心打铃调度器：秒级心跳，脱离 UI 生命周期常驻运行。
class SchedulerService {
  Timer? _timer;
  DateTime? _lastTick;
  final Set<String> _firedKeys = <String>{};

  Timetable? Function()? timetableProvider;
  bool Function()? isRunning;
  bool Function()? shouldSkipToday;
  BellFireCallback? onFire;

  bool get isActive => _timer != null;

  void start() {
    _timer?.cancel();
    _lastTick = AppClock.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void reset() {
    _firedKeys.clear();
    _lastTick = AppClock.now();
  }

  void _tick() {
    final now = AppClock.now();
    final last = _lastTick;
    _lastTick = now;
    if (last == null) return;

    // 系统休眠/卡顿唤醒：间隔明显大于心跳周期时，检查最近一分钟的遗漏。
    if (now.difference(last).inSeconds >= 65) {
      _fireMissed(now);
    }

    if (isRunning?.call() != true) return;
    if (shouldSkipToday?.call() == true) return;

    final timetable = timetableProvider?.call();
    if (timetable == null) return;

    final event = timetable.eventAt(now);
    if (event == null) return;

    final key = triggerKey(now);
    if (_firedKeys.contains(key)) return;
    _firedKeys.add(key);
    _pruneKeys(now);
    onFire?.call(event, catchUp: false);
  }

  /// 唤醒后若刚好错过时间点，1 分钟内补发一次。
  void _fireMissed(DateTime now) {
    if (isRunning?.call() != true) return;
    if (shouldSkipToday?.call() == true) return;

    final timetable = timetableProvider?.call();
    if (timetable == null) return;

    for (var minutesAgo = 1; minutesAgo <= 2; minutesAgo++) {
      final moment = now.subtract(Duration(minutes: minutesAgo));
      final delta = now.difference(moment).inSeconds;
      if (delta > 90) continue;
      final key = triggerKey(moment);
      if (_firedKeys.contains(key)) continue;
      final event = timetable.eventAt(moment);
      if (event == null) continue;
      _firedKeys.add(key);
      onFire?.call(event, catchUp: true);
      return;
    }
  }

  void _pruneKeys(DateTime now) {
    final today = dateKey(now);
    _firedKeys.removeWhere((key) => !key.startsWith(today));
    if (_firedKeys.length > 200) {
      _firedKeys.clear();
    }
  }
}