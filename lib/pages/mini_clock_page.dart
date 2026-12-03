import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

import '../app_state.dart';
import '../services/app_clock.dart';
import '../utils/time_utils.dart';

/// 迷你置顶时钟：140x60 无边框窗口，可拖动，双击还原主界面。
class MiniClockPage extends StatefulWidget {
  const MiniClockPage({super.key});

  @override
  State<MiniClockPage> createState() => _MiniClockPageState();
}

class _MiniClockPageState extends State<MiniClockPage> {
  static const Size _miniSize = Size(140, 60);

  Timer? _timer;
  DateTime _now = AppClock.now();
  Size? _originalSize;
  Offset? _originalPosition;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _applyMiniWindow();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = AppClock.now());
    });
  }

  Future<void> _applyMiniWindow() async {
    try {
      _originalSize = await windowManager.getSize();
      _originalPosition = await windowManager.getPosition();
      await windowManager.setMinimumSize(const Size(120, 50));
      await windowManager.setResizable(false);
      await windowManager.setAsFrameless();
      await windowManager.setAlwaysOnTop(true);
      await windowManager.setSkipTaskbar(true);
      await windowManager.setSize(_miniSize);
      await _moveToBottomCenter();
    } catch (_) {}
  }

  Future<void> _moveToBottomCenter() async {
    try {
      final display = await screenRetriever.getPrimaryDisplay();
      final areaPos = display.visiblePosition ?? Offset.zero;
      final areaSize = display.visibleSize ?? display.size;
      const margin = 8.0;
      final x = areaPos.dx + (areaSize.width - _miniSize.width) / 2;
      final y = areaPos.dy + areaSize.height - _miniSize.height - margin;
      await windowManager.setPosition(Offset(x, y));
    } catch (_) {}
  }

  Future<void> _restore({bool pop = true}) async {
    if (_restoring) return;
    _restoring = true;
    try {
      await windowManager.setResizable(true);
      await windowManager.setMinimumSize(const Size(860, 600));
      await windowManager.setTitleBarStyle(TitleBarStyle.normal);
      await windowManager.setAlwaysOnTop(false);
      await windowManager.setSkipTaskbar(false);
      if (_originalSize != null) {
        await windowManager.setSize(_originalSize!);
      }
      if (_originalPosition != null) {
        await windowManager.setPosition(_originalPosition!);
      }
    } catch (_) {}
    if (pop && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (!_restoring) {
      unawaited(_restore(pop: false));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final next = state.nextEvent;
    final remaining = state.timeToNext;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => windowManager.startDragging(),
        onDoubleTap: () => _restore(),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xF00E1729),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x33FFFFFF)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => _restore(),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: const Color(0x222F6BFF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    size: 14,
                    color: Color(0xFF8CB0FF),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatHourMinute(_now),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        letterSpacing: 0.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      next == null
                          ? '课时已结束'
                          : '${next.time} ${remaining == null ? '' : '· ${durationText(remaining)}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF93A4C7),
                        fontSize: 9.5,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}