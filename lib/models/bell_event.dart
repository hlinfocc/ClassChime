import 'package:flutter/material.dart';

/// 打铃事件类型
enum BellType { up, down, breakTime, custom }

extension BellTypeX on BellType {
  String get label => switch (this) {
        BellType.up => '上课',
        BellType.down => '下课',
        BellType.breakTime => '课间',
        BellType.custom => '自定义',
      };

  IconData get icon => switch (this) {
        BellType.up => Icons.login_rounded,
        BellType.down => Icons.logout_rounded,
        BellType.breakTime => Icons.free_breakfast_rounded,
        BellType.custom => Icons.notifications_active_rounded,
      };

  Color get color => switch (this) {
        BellType.up => const Color(0xFF2F6BFF),
        BellType.down => const Color(0xFF00A870),
        BellType.breakTime => const Color(0xFFF59E0B),
        BellType.custom => const Color(0xFF8B5CF6),
      };

  String get defaultTts => switch (this) {
        BellType.up => '上课时间到了',
        BellType.down => '下课时间到了',
        BellType.breakTime => '课间休息时间到了',
        BellType.custom => '提醒时间到了',
      };
}

class BellEvent {
  BellEvent({
    required this.id,
    required this.time,
    required this.type,
    required this.message,
    required this.ttsText,
    this.enabled = true,
  });

  factory BellEvent.create({
    required String time,
    required BellType type,
    String? message,
    String? ttsText,
  }) {
    return BellEvent(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      time: time,
      type: type,
      message: message ?? '${type.label}提醒',
      ttsText: ttsText ?? type.defaultTts,
    );
  }

  /// 24 小时制 "HH:mm"
  String time;
  BellType type;
  String message;
  String ttsText;
  bool enabled;
  String id;

  int get hour => int.tryParse(time.split(':').first) ?? 0;
  int get minute => int.tryParse(time.split(':').last) ?? 0;

  BellEvent copyWith({
    String? time,
    BellType? type,
    String? message,
    String? ttsText,
    bool? enabled,
  }) {
    return BellEvent(
      id: id,
      time: time ?? this.time,
      type: type ?? this.type,
      message: message ?? this.message,
      ttsText: ttsText ?? this.ttsText,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'time': time,
        'type': type.index,
        'message': message,
        'ttsText': ttsText,
        'enabled': enabled,
      };

  factory BellEvent.fromMap(Map<dynamic, dynamic> map) {
    final typeIndex = (map['type'] as int?) ?? 0;
    return BellEvent(
      id: (map['id'] as String?) ?? '',
      time: (map['time'] as String?) ?? '08:00',
      type: BellType.values[typeIndex.clamp(0, BellType.values.length - 1)],
      message: (map['message'] as String?) ?? '',
      ttsText: (map['ttsText'] as String?) ?? '',
      enabled: (map['enabled'] as bool?) ?? true,
    );
  }
}