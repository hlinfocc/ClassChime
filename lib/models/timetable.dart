
import 'bell_event.dart';
import 'lesson.dart';

/// 周课表：一份课表对应一周的课程安排（周一~周日），不再按班级区分。
class Timetable {
  Timetable({
    required this.id,
    required this.name,
    required this.lessons,
    this.defaultDuration = 40,
    this.firstWeekStart,
    this.isDefault = false,
    this.sortOrder = 0,
  });

  String id;
  String name;
  List<Lesson> lessons;
  /// 默认课时时长（分钟）
  int defaultDuration;
  /// 第一周的周一日期，用于计算单双周；null 视为全周触发
  DateTime? firstWeekStart;
  bool isDefault;
  /// 课表排序序号，越小越靠前
  int sortOrder;

  /// 返回某星期几的所有课程，按节次排序
  List<Lesson> lessonsOfDay(int weekday) {
    final list = lessons.where((l) => l.weekday == weekday).toList();
    list.sort((a, b) {
      final c = a.index.compareTo(b.index);
      if (c != 0) return c;
      return a.startTime.compareTo(b.startTime);
    });
    return list;
  }

  /// 判断某日是否落在单/双周，与 lesson 的 parity 是否匹配
  bool shouldFireOn(DateTime day, WeekParity parity) {
    if (parity == WeekParity.both) return true;
    final start = firstWeekStart;
    if (start == null) return true;
    final diffDays = DateTime(day.year, day.month, day.day)
        .difference(DateTime(start.year, start.month, start.day))
        .inDays;
    if (diffDays < 0) return false;
    final weekNumber = diffDays ~/ 7 + 1;
    final isOdd = weekNumber % 2 == 1;
    return parity == WeekParity.odd ? isOdd : !isOdd;
  }

  /// 计算某日某时分应触发的打铃事件（上课或下课）
  BellEvent? eventAt(DateTime now) {
    final weekday = now.weekday;
    final hour = now.hour;
    final minute = now.minute;
    for (final lesson in lessons) {
      if (!lesson.enabled) continue;
      if (lesson.weekday != weekday) continue;
      if (!shouldFireOn(now, lesson.parity)) continue;

      final name = lesson.name.isEmpty ? '第 ${lesson.index} 节课' : lesson.name;

      // 上课时间匹配
      if (lesson.startHour == hour && lesson.startMinute == minute) {
        final msg = lesson.upMessage.isNotEmpty
            ? lesson.upMessage
            : '$name 上课';
        return BellEvent(
          id: '${lesson.id}-up',
          time: lesson.startTime,
          type: BellType.up,
          message: msg,
          ttsText: BellType.up.defaultTts,
        );
      }

      // 下课时间匹配
      final endH = lesson.endHour(defaultDuration);
      final endM = lesson.endMinute(defaultDuration);
      if (endH == hour && endM == minute) {
        final msg = lesson.downMessage.isNotEmpty
            ? lesson.downMessage
            : '$name 下课';
        return BellEvent(
          id: '${lesson.id}-down',
          time: lesson.endTime(defaultDuration),
          type: BellType.down,
          message: msg,
          ttsText: BellType.down.defaultTts,
        );
      }
    }
    return null;
  }

  /// 计算某日所有应触发的打铃事件（用于今日铃声列表）
  List<BellEvent> eventsOf(DateTime day) {
    final result = <BellEvent>[];
    for (final lesson in lessonsOfDay(day.weekday)) {
      if (!lesson.enabled) continue;
      if (!shouldFireOn(day, lesson.parity)) continue;
      final name = lesson.name.isEmpty ? '第 ${lesson.index} 节课' : lesson.name;
      result.add(BellEvent(
        id: '${lesson.id}-up',
        time: lesson.startTime,
        type: BellType.up,
        message: lesson.upMessage.isNotEmpty ? lesson.upMessage : '$name 上课',
        ttsText: BellType.up.defaultTts,
      ));
      result.add(BellEvent(
        id: '${lesson.id}-down',
        time: lesson.endTime(defaultDuration),
        type: BellType.down,
        message: lesson.downMessage.isNotEmpty
            ? lesson.downMessage
            : '$name 下课',
        ttsText: BellType.down.defaultTts,
      ));
    }
    result.sort((a, b) => a.time.compareTo(b.time));
    return result;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'isDefault': isDefault,
        'defaultDuration': defaultDuration,
        'firstWeekStart': firstWeekStart?.toIso8601String(),
        'sortOrder': sortOrder,
        'lessons': lessons.map((l) => l.toMap()).toList(),
      };

  factory Timetable.fromMap(Map<dynamic, dynamic> map) {
    final rawLessons = map['lessons'];
    final startStr = map['firstWeekStart'] as String?;
    return Timetable(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? '未命名课表',
      isDefault: (map['isDefault'] as bool?) ?? false,
      defaultDuration: (map['defaultDuration'] as int?) ?? 40,
      firstWeekStart: startStr != null ? DateTime.tryParse(startStr) : null,
      sortOrder: (map['sortOrder'] as int?) ?? 0,
      lessons: rawLessons is List
          ? rawLessons.whereType<Map>().map((e) => Lesson.fromMap(e)).toList()
          : <Lesson>[],
    );
  }
}

