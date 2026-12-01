import 'package:hive/hive.dart';

import 'timetable.dart';

/// 手写 Hive 适配器，避免依赖 build_runner 代码生成。
class TimetableAdapter extends TypeAdapter<Timetable> {
  @override
  final int typeId = 2;

  @override
  Timetable read(BinaryReader reader) {
    final map = reader.readMap();
    return Timetable.fromMap(map);
  }

  @override
  void write(BinaryWriter writer, Timetable obj) {
    writer.writeMap(obj.toMap());
  }
}