/// 全局应用时钟。
///
/// 默认与系统本地时间一致；完成 NTP 校准后叠加一个偏移量，
/// 使打铃调度与界面显示都使用校准后的时间，而不修改 Windows 系统时间。
class AppClock {
  AppClock._();

  static Duration _offset = Duration.zero;

  /// 当前使用的偏移量（NTP 时间 - 本地时间）。
  static Duration get offset => _offset;

  /// 是否已应用了非零偏移。
  static bool get isAdjusted => _offset != Duration.zero;

  /// 当前应用时间（本地时区）。
  static DateTime now() => DateTime.now().add(_offset);

  /// 应用偏移量。
  static void applyOffset(Duration offset) {
    _offset = offset;
  }

  /// 清除偏移，恢复为系统本地时间。
  static void reset() {
    _offset = Duration.zero;
  }
}