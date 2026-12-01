import 'package:flutter_test/flutter_test.dart';

import 'package:class_chime/models/lesson.dart';
import 'package:class_chime/models/timetable.dart';
import 'package:class_chime/utils/time_utils.dart';

Lesson _lesson(
  int weekday,
  int index,
  String start, {
  WeekParity parity = WeekParity.both,
  int? duration,
}) =>
    Lesson(
      id: 'L$weekday-$index',
      weekday: weekday,
      index: index,
      startTime: start,
      parity: parity,
      duration: duration,
    );

Timetable _tt(
  List<Lesson> lessons, {
  DateTime? firstWeek,
  int duration = 45,
}) =>
    Timetable(
      id: 't',
      name: 't',
      lessons: lessons,
      defaultDuration: duration,
      firstWeekStart: firstWeek,
    );

void main() {
  group('time utils', () {
    test('format helpers', () {
      final time = DateTime(2026, 11, 23, 8, 5, 9);
      expect(formatHourMinute(time), '08:05');
      expect(formatClock(time), '08:05:09');
      expect(format2(3), '03');
      expect(dateKey(time), '2026-11-23');
      expect(triggerKey(time), '2026-11-23 08:05');
      expect(weekdayLabel(time), '周一');
      expect(durationText(const Duration(seconds: 65)), '01:05');
      expect(
        durationText(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '01:02:03',
      );
    });

    test('parseTimeOfDay', () {
      final day = DateTime(2026, 11, 23);
      final parsed = parseTimeOfDay('14:35', day);
      expect(parsed, DateTime(2026, 11, 23, 14, 35));
      expect(parseTimeOfDay('bad', day), isNull);
    });

    test('addMinutes 支持跨时段', () {
      expect(addMinutes('08:20', 45), '09:05');
      expect(addMinutes('23:30', 45), '00:15');
    });

    test('Lesson 下课时间按课时时长自动计算', () {
      expect(_lesson(1, 1, '08:20', duration: 45).endTime(45), '09:05');
      // 单节覆盖为 40 分钟
      expect(_lesson(1, 2, '09:10', duration: 40).endTime(45), '09:50');
      // 未指定则使用课表默认 45 分钟
      expect(_lesson(1, 3, '10:00').endTime(45), '10:45');
    });

    test('单双周判断基于第一周日期', () {
      final firstWeek = DateTime(2026, 11, 23); // 周一，第 1 周（单周）
      final tt = _tt(<Lesson>[], firstWeek: firstWeek);
      final week1 = DateTime(2026, 11, 23); // 单周
      final week2 = DateTime(2026, 11, 30); // 双周
      expect(tt.shouldFireOn(week1, WeekParity.odd), isTrue);
      expect(tt.shouldFireOn(week1, WeekParity.even), isFalse);
      expect(tt.shouldFireOn(week2, WeekParity.odd), isFalse);
      expect(tt.shouldFireOn(week2, WeekParity.even), isTrue);
      expect(tt.shouldFireOn(week2, WeekParity.both), isTrue);
    });

    test('eventsOf 过滤单双周', () {
      final firstWeek = DateTime(2026, 11, 23);
      final tt = _tt(
        [
          _lesson(1, 1, '08:00', parity: WeekParity.both),
          _lesson(1, 2, '09:00', parity: WeekParity.even),
        ],
        firstWeek: firstWeek,
      );
      // 单周：仅第 1 节的 上 + 下，共 2 个
      expect(tt.eventsOf(DateTime(2026, 11, 23)).length, 2);
      // 双周：两节各 上 + 下，共 4 个
      expect(tt.eventsOf(DateTime(2026, 11, 30)).length, 4);
    });

    test('nextOccurrence 找到当天更晚的铃', () {
      final now = DateTime(2026, 11, 23, 8, 0); // 周一
      final tt = _tt([_lesson(1, 1, '09:00')]);
      expect(
        nextOccurrence(timetable: tt, now: now, skipWeekend: true),
        DateTime(2026, 11, 23, 9, 0),
      );
    });

    test('nextOccurrence 跨天滚动', () {
      final now = DateTime(2026, 11, 23, 23, 0); // 周一 23:00
      final tt = _tt([
        _lesson(1, 1, '08:00'),
        _lesson(2, 1, '08:00'),
      ]);
      expect(
        nextOccurrence(timetable: tt, now: now, skipWeekend: true),
        DateTime(2026, 11, 24, 8, 0),
      );
    });

    test('nextOccurrence 跳过周末与节假日', () {
      final now = DateTime(2026, 11, 27, 18, 0); // 周五
      final lessons = [
        for (var w = 1; w <= 5; w++) _lesson(w, 1, '08:00'),
      ];
      final tt = _tt(lessons);
      expect(
        nextOccurrence(timetable: tt, now: now, skipWeekend: true),
        DateTime(2026, 11, 30, 8, 0),
      );
      // 跳过 11-30 后应落到 12-01（周二）
      expect(
        nextOccurrence(
          timetable: tt,
          now: now,
          skipWeekend: true,
          skippedDates: {'2026-11-30'},
        ),
        DateTime(2026, 12, 1, 8, 0),
      );
    });

    test('nextOccurrence 无课程时返回 null', () {
      final tt = _tt(<Lesson>[]);
      expect(
        nextOccurrence(
          timetable: tt,
          now: DateTime(2026, 11, 23, 8),
          skipWeekend: true,
        ),
        isNull,
      );
    });
  });
}