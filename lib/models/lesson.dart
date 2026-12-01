import 'package:flutter/material.dart';

/// 单双周模式
enum WeekParity {
  /// 仅单周（第 1、3、5... 周）
  odd,
  /// 仅双周（第 2、4、6... 周）
  even,
  /// 单双周都有
  both,
}

extension WeekParityX on WeekParity {
  String get label => switch (this) {
        WeekParity.odd => '单周',
        WeekParity.even => '双周',
        WeekParity.both => '全周',
      };

  String get short => switch (this) {
        WeekParity.odd => '单',
        WeekParity.even => '双',
        WeekParity.both => '全',
      };

  Color get color => switch (this) {
        WeekParity.odd => const Color(0xFF8B5CF6),
        WeekParity.even => const Color(0xFF0EA5E9),
        WeekParity.both => const Color(0xFF10B981),
      };
}

/// 一节课：在某星期几的第 N 节，从 startTime 开始，时长 duration 分钟。
/// 下课时间由 startTime + duration 自动计算。
class Lesson {
  Lesson({
    required this.id,
    required this.weekday,
    required this.index,
    required this.startTime,
    required this.parity,
    this.duration,
    this.name = '',
    this.enabled = true,
    this.upMessage = '',
    this.downMessage = '',
  });

  /// 唯一标识
  String id;
  /// 星期几，1=周一 ... 7=周日
  int weekday;
  /// 第几节，从 1 开始
  int index;
  /// 上课时间 "HH:mm"
  String startTime;
  /// 课时时长（分钟），null 表示用课表默认时长
  int? duration;
  WeekParity parity;
  /// 课程名（可选）
  String name;
  bool enabled;
  /// 自定义上课播报标题，空则用默认
  String upMessage;
  /// 自定义下课播报标题，空则用默认
  String downMessage;

  int get startHour => int.tryParse(startTime.split(':').first) ?? 0;
  int get startMinute => int.tryParse(startTime.split(':').last) ?? 0;

  /// 给定课表默认时长，返回本节实际时长（分钟）
  int resolveDuration(int defaultDuration) =>
      (duration ?? defaultDuration).clamp(1, 600);

  /// 给定默认时长，返回下课时间 "HH:mm"
  String endTime(int defaultDuration) {
    final mins = startHour * 60 + startMinute + resolveDuration(defaultDuration);
    final h = (mins ~/ 60) % 24;
    final m = mins % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  int endHour(int defaultDuration) =>
      int.tryParse(endTime(defaultDuration).split(':').first) ?? 0;
  int endMinute(int defaultDuration) =>
      int.tryParse(endTime(defaultDuration).split(':').last) ?? 0;

  Lesson copyWith({
    int? weekday,
    int? index,
    String? startTime,
    int? duration,
    WeekParity? parity,
    String? name,
    bool? enabled,
    String? upMessage,
    String? downMessage,
  }) {
    return Lesson(
      id: id,
      weekday: weekday ?? this.weekday,
      index: index ?? this.index,
      startTime: startTime ?? this.startTime,
      duration: duration ?? this.duration,
      parity: parity ?? this.parity,
      name: name ?? this.name,
      enabled: enabled ?? this.enabled,
      upMessage: upMessage ?? this.upMessage,
      downMessage: downMessage ?? this.downMessage,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'weekday': weekday,
        'index': index,
        'startTime': startTime,
        'duration': duration,
        'parity': parity.index,
        'name': name,
        'enabled': enabled,
        'upMessage': upMessage,
        'downMessage': downMessage,
      };

  factory Lesson.fromMap(Map<dynamic, dynamic> map) {
    final parityIndex = (map['parity'] as int?) ?? 2;
    return Lesson(
      id: (map['id'] as String?) ?? '',
      weekday: (map['weekday'] as int?) ?? 1,
      index: (map['index'] as int?) ?? 1,
      startTime: (map['startTime'] as String?) ?? '08:00',
      duration: (map['duration'] as int?),
      parity: WeekParity.values[parityIndex.clamp(0, WeekParity.values.length - 1)],
      name: (map['name'] as String?) ?? '',
      enabled: (map['enabled'] as bool?) ?? true,
      upMessage: (map['upMessage'] as String?) ?? '',
      downMessage: (map['downMessage'] as String?) ?? '',
    );
  }
}