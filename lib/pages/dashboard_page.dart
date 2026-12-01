import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import '../app_state.dart';
import '../models/bell_event.dart';
import '../theme.dart';
import '../utils/time_utils.dart';
import '../widgets/common.dart';
import 'mini_clock_page.dart';
import 'settings_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF6F8FE), Color(0xFFEEF2FB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 18, 26, 20),
            child: Column(
              children: [
                _Header(state: state),
                const SizedBox(height: 18),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 880;
                      final clock = _ClockPanel(state: state);
                      final timeline = _TimelinePanel(state: state);
                      if (narrow) {
                        return SingleChildScrollView(
                          child: Column(
                            children: [
                              SizedBox(height: 420, child: clock),
                              const SizedBox(height: 16),
                              SizedBox(height: 400, child: timeline),
                            ],
                          ),
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(width: 356, child: clock),
                          const SizedBox(width: 18),
                          Expanded(child: timeline),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _ControlBar(state: state),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandMark(size: 40),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              '课铃 ClassChime',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            SizedBox(height: 1),
            Text(
              '桌面智能打铃系统',
              style: TextStyle(fontSize: 11.5, color: AppColors.textFaint),
            ),
          ],
        ),
        const SizedBox(width: 24),
        _TimetableSwitch(state: state),
        const Spacer(),
        StatusPill(
          label: state.isRunning ? '运行中' : '已停止',
          color: state.isRunning ? AppColors.success : AppColors.textSecondary,
          icon: state.isRunning
              ? Icons.play_circle_fill_rounded
              : Icons.pause_circle_filled_rounded,
        ),
        const SizedBox(width: 12),
        _IconAction(
          icon: Icons.fullscreen_rounded,
          tooltip: '迷你悬浮时钟',
          onTap: () => _openMiniClock(context),
        ),
        const SizedBox(width: 8),
        _IconAction(
          icon: Icons.tune_rounded,
          tooltip: '设置',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SettingsPage()),
          ),
        ),
        const SizedBox(width: 8),
        _IconAction(
          icon: Icons.remove_rounded,
          tooltip: '最小化',
          onTap: () => windowManager.minimize(),
        ),
      ],
    );
  }

  void _openMiniClock(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, animation, _) => const MiniClockPage(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }
}

class _TimetableSwitch extends StatelessWidget {
  const _TimetableSwitch({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final current = state.currentTimetable;
    return PopupMenuButton<String>(
      tooltip: '切换课表',
      offset: const Offset(0, 46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (id) => state.selectTimetable(id),
      itemBuilder: (context) => [
        for (final timetable in state.timetables)
          PopupMenuItem(
            value: timetable.id,
            child: Row(
              children: [
                Icon(
                  timetable.isDefault
                      ? Icons.star_rounded
                      : Icons.calendar_today_rounded,
                  size: 16,
                  color: timetable.isDefault
                      ? AppColors.warning
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Text(timetable.name),
                if (timetable.id == state.currentTimetableId) ...[
                  const Spacer(),
                  const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFE3E9F4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_month_rounded,
              size: 15,
              color: AppColors.primary,
            ),
            const SizedBox(width: 7),
            Text(
              current?.name ?? '未选择课表',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 17,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE3E9F4)),
          ),
          child: Icon(icon, size: 18, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _ClockPanel extends StatelessWidget {
  const _ClockPanel({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final now = state.now;
    final next = state.nextEvent;
    final remaining = state.timeToNext;
    final skipped = state.isTodaySkipped;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.night, AppColors.nightAlt],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24101B33),
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: state.isRunning
                      ? const Color(0xFF4ADE80)
                      : const Color(0xFF64748B),
                  boxShadow: state.isRunning
                      ? const [
                          BoxShadow(
                            color: Color(0x804ADE80),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                state.isRunning ? '正在守候打铃' : '打铃已暂停',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFA9B7D6),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (skipped)
                const StatusPill(
                  label: '今日跳过',
                  color: AppColors.warning,
                  icon: Icons.weekend_rounded,
                  filled: false,
                ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatHourMinute(now),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 62,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  letterSpacing: -1.5,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Text(
                  format2(now.second),
                  style: const TextStyle(
                    color: Color(0xFF7C8DB3),
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${dateLabel(now)} · ${weekdayLabel(now)}',
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF93A4C7),
            ),
          ),
          const SizedBox(height: 22),
          const Divider(color: Color(0x1AFFFFFF), height: 1),
          const SizedBox(height: 20),
          const Text(
            '下一次铃声',
            style: TextStyle(
              fontSize: 11.5,
              color: Color(0xFF93A4C7),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          if (next == null)
            const Text(
              '今日已无打铃安排',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            )
          else ...[
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: next.type.color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    next.type.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: next.type.color.withValues(alpha: 0.95),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  next.time,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                Text(
                  remaining == null ? '--:--' : durationText(remaining),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8CB0FF),
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              next.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFFC9D4EC),
                height: 1.5,
              ),
            ),
          ],
          const Spacer(),
          if (state.lastFiredEvent != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    size: 14,
                    color: Color(0xFF8CB0FF),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${state.lastFiredWasCatchUp ? '补发 · ' : ''}${state.lastFiredEvent!.message}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFC9D4EC),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (state.currentTimetable != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.playlist_play_rounded,
                    size: 14,
                    color: Color(0xFF8CB0FF),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${state.currentTimetable!.name} · 今日 ${state.currentEvents.length} 个铃声',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFC9D4EC),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelinePanel extends StatelessWidget {
  const _TimelinePanel({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final events = state.currentEvents;
    final next = state.nextEvent;

    return SectionCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '今日铃声',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4FE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${events.length} 个',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                weekdayLabel(state.now),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: events.isEmpty
                ? EmptyState(
                    icon: Icons.playlist_add_rounded,
                    title: '还没有打铃时间点',
                    subtitle: '前往设置，为当前课表添加上课、下课铃声。',
                    action: OutlinedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsPage(),
                        ),
                      ),
                      child: const Text('去添加'),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: events.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final event = events[index];
                      final isNext =
                          next != null && event.id == next.id;
                      return _EventRow(
                        event: event,
                        isNext: isNext,
                        passed: event.time.compareTo(
                                formatHourMinute(state.now)) <
                            0,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.event,
    required this.isNext,
    required this.passed,
  });

  final BellEvent event;
  final bool isNext;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final color = event.type.color;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: isNext
            ? const Color(0xFFF2F6FF)
            : const Color(0xFFFAFBFE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isNext ? const Color(0xFFC7D8FF) : const Color(0xFFEDF1F9),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Text(
              event.time,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isNext ? FontWeight.w700 : FontWeight.w600,
                color: isNext
                    ? AppColors.primary
                    : (passed ? AppColors.textFaint : AppColors.textPrimary),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(event.type.icon, size: 15, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  event.message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: passed && !isNext
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '播报：${event.ttsText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textFaint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isNext)
            const StatusPill(
              label: '即将响铃',
              color: AppColors.primary,
              icon: Icons.bolt_rounded,
            )
          else if (!event.enabled)
            const StatusPill(
              label: '已停用',
              color: AppColors.textFaint,
              filled: false,
            )
          else
            StatusPill(label: event.type.label, color: color),
        ],
      ),
    );
  }
}

class _ControlBar extends StatelessWidget {
  const _ControlBar({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      radius: 18,
      child: Row(
        children: [
          FilledButton.icon(
            onPressed: state.toggleBells,
            style: FilledButton.styleFrom(
              backgroundColor:
                  state.isRunning ? const Color(0xFFE5484D) : AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            ),
            icon: Icon(
              state.isRunning
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              size: 20,
            ),
            label: Text(state.isRunning ? '暂停打铃' : '启动打铃'),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: state.testVoice,
            icon: const Icon(Icons.record_voice_over_rounded, size: 17),
            label: const Text('语音测试'),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: state.testBell,
            icon: const Icon(Icons.music_note_rounded, size: 17),
            label: const Text('铃声测试'),
          ),
          const Spacer(),
          const Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: AppColors.textFaint,
          ),
          const SizedBox(width: 6),
          const Text(
            '关闭窗口将最小化到系统托盘，打铃不中断',
            style: TextStyle(fontSize: 11.5, color: AppColors.textFaint),
          ),
        ],
      ),
    );
  }
}