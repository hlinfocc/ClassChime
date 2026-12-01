import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models/timetable.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'dashboard_page.dart';

/// 启动倒计时选择页：3 秒内可选择课表，否则自动加载默认课表。
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  static const int _total = 3;
  int _remain = _total;
  Timer? _timer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remain--);
      if (_remain <= 0) {
        _enter(context.read<AppState>().defaultTimetable);
      }
    });
  }

  Future<void> _enter(Timetable? timetable) async {
    if (_navigated) return;
    _navigated = true;
    _timer?.cancel();
    final state = context.read<AppState>();
    if (timetable != null) {
      await state.selectTimetable(timetable.id);
    }
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, animation, _) => FadeTransition(
          opacity: animation,
          child: const DashboardPage(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final timetables = state.timetables;
    final fallback = state.defaultTimetable;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF7F9FF), Color(0xFFEDF2FE), Color(0xFFE7EEFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -120,
              right: -80,
              child: _Glow(size: 360, color: AppColors.primary),
            ),
            Positioned(
              bottom: -140,
              left: -100,
              child: _Glow(size: 340, color: const Color(0xFF9DB8FF)),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const BrandMark(size: 44),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              '课铃 ClassChime',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '让每一次上下课，都准时响起。',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                '选择今日课表',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                fallback == null
                                    ? '尚未配置课表，请进入控制台后添加。'
                                    : '$_remain 秒后自动加载「${fallback.name}」，点击卡片可立即切换。',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        _CountdownRing(
                          total: _total,
                          remain: _remain > 0 ? _remain : 0,
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      height: 170,
                      child: timetables.isEmpty
                          ? SectionCard(
                              child: EmptyState(
                                icon: Icons.calendar_month_rounded,
                                title: '尚未配置课表',
                                subtitle: '先进入控制台，再前往设置添加课表与打铃时间点。',
                                action: FilledButton(
                                  onPressed: () => _enter(fallback),
                                  child: const Text('进入控制台'),
                                ),
                              ),
                            )
                          : ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: timetables.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 16),
                              itemBuilder: (context, index) {
                                final timetable = timetables[index];
                                return _TimetableTile(
                                  timetable: timetable,
                                  selected: timetable.id ==
                                      state.currentTimetableId,
                                  onTap: () => _enter(timetable),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        const Icon(
                          Icons.shield_moon_rounded,
                          size: 16,
                          color: AppColors.textFaint,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '断网可用 · 数据仅保存在本机 · 开机静默运行',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textFaint.withValues(alpha: 0.95),
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => _enter(fallback),
                          child: const Text('跳过倒计时'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownRing extends StatelessWidget {
  const _CountdownRing({required this.total, required this.remain});

  final int total;
  final int remain;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : (remain / total).clamp(0.0, 1.0);
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 6,
              backgroundColor: const Color(0xFFDDE6FA),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$remain',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '秒',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimetableTile extends StatelessWidget {
  const _TimetableTile({
    required this.timetable,
    required this.selected,
    required this.onTap,
  });

  final Timetable timetable;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final firstLesson = timetable.lessons.isEmpty
        ? null
        : (timetable.lessons..sort((a, b) => a.startTime.compareTo(b.startTime)))
            .first;
    final next = firstLesson == null ? null : firstLesson.startTime;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 230,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFE6EBF5),
            width: selected ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? const Color(0x1F2F6BFF)
                  : const Color(0x0A1B2A4A),
              blurRadius: selected ? 24 : 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF3FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                const Spacer(),
                if (timetable.isDefault)
                  const StatusPill(
                    label: '默认',
                    color: AppColors.success,
                    icon: Icons.star_rounded,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              timetable.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${timetable.lessons.length} 节课程',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: AppColors.textFaint,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '首个铃声 $next',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textFaint,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.18), color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}