import '../models/timetable.dart';

DateTime? parseTimeOfDay(String hm, DateTime day) {
  final parts = hm.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return DateTime(day.year, day.month, day.day, hour, minute);
}

String format2(int value) => value.toString().padLeft(2, '0');

String formatHourMinute(DateTime time) =>
    '${format2(time.hour)}:${format2(time.minute)}';

String formatClock(DateTime time) =>
    '${format2(time.hour)}:${format2(time.minute)}:${format2(time.second)}';

String formatHourMinuteText(String hm) => hm;

String weekdayLabel(DateTime time) {
  const labels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  return labels[time.weekday - 1];
}

String weekdayShort(int weekday) {
  const labels = ['一', '二', '三', '四', '五', '六', '日'];
  return labels[weekday - 1];
}

String dateLabel(DateTime time) =>
    '${time.year} 年 ${time.month} 月 ${time.day} 日';

String dateKey(DateTime time) =>
    '${time.year}-${format2(time.month)}-${format2(time.day)}';

String triggerKey(DateTime time) =>
    '${dateKey(time)} ${format2(time.hour)}:${format2(time.minute)}';

String durationText(Duration duration) {
  final total = duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  if (hours > 0) {
    return '${format2(hours)}:${format2(minutes)}:${format2(seconds)}';
  }
  return '${format2(minutes)}:${format2(seconds)}';
}

/// 把 "HH:mm" 加若干分钟，返回 "HH:mm"（自动跨天取模 24）
String addMinutes(String hm, int mins) {
  final parts = hm.split(':');
  final h = int.tryParse(parts[0]) ?? 0;
  final m = int.tryParse(parts[1]) ?? 0;
  final total = (h * 60 + m + mins) % (24 * 60);
  final nh = total ~/ 60;
  final nm = total % 60;
  return '${format2(nh)}:${format2(nm)}';
}

/// 返回 [now] 之后最近的一个有效触发时刻（按周课表 + 单双周 + 跳过日），
/// 最多向后查找 14 天。
DateTime? nextOccurrence({
  required Timetable timetable,
  required DateTime now,
  required bool skipWeekend,
  Set<String> skippedDates = const {},
}) {
  for (var offset = 0; offset <= 14; offset++) {
    final day = DateTime(now.year, now.month, now.day)
        .add(Duration(days: offset));
    if (skipWeekend && day.weekday >= DateTime.saturday) continue;
    if (skippedDates.contains(dateKey(day))) continue;
    final events = timetable.eventsOf(day);
    for (final event in events) {
      final dt = parseTimeOfDay(event.time, day);
      if (dt != null && dt.isAfter(now)) return dt;
    }
  }
  return null;
}