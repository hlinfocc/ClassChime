import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'app_logger.dart';

/// 语音播报服务：优先使用 Windows SAPI 中文语音，
/// 中文引擎缺失时可按需回退播放内置提示音。
class TtsService {
  static final FlutterTts _tts = FlutterTts();
  static final AudioPlayer _player = AudioPlayer();
  static bool _hasChineseVoice = true;
  static bool _initialized = false;

  static Completer<void>? _bellDone;


  static bool get hasChineseVoice => _hasChineseVoice;
  static bool get initialized => _initialized;

  static Future<void> init() async {
    AppLogger.log('tts', 'init begin');
    try {
      await _tts.setLanguage('zh-CN');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      final languages = await _tts.getLanguages;
      if (languages is List && languages.isNotEmpty) {
        _hasChineseVoice = languages
            .map((e) => e.toString().toLowerCase())
            .any((e) => e.contains('zh') || e.contains('chinese'));
      }
      _initialized = true;
      AppLogger.log('tts', 'init done hasChineseVoice=$_hasChineseVoice');
    } catch (error) {
      _initialized = false;
      AppLogger.log('tts', 'init failed: $error');
    }
  }

  /// 朗读播报内容；[fallbackToBell] 为 true 时在缺少中文语音的情况下
  /// 退化为播放提示音。
  static Future<void> speak(
    String text, {
    bool fallbackToBell = true,
  }) async {
    final content = text.trim();
    if (content.isEmpty) return;
    AppLogger.log('tts', 'speak: $content');
    if (_hasChineseVoice) {
      try {
        await _tts.stop();
        await _tts.speak(content);
        return;
      } catch (error) {
        _hasChineseVoice = false;
        AppLogger.log('tts', 'speak failed, fallback to bell: $error');
      }
    }
    if (fallbackToBell) await playBell();
  }

  /// 播放内置铃声。[wait] 为 true 时等待铃声播放结束
  /// （用于「先铃声、后语音」的顺序控制）。
  static Future<void> playBell({bool wait = false}) async {
    if (!wait) {
      try {
        await _player.stop();
        await _player.play(AssetSource('bell_sound.wav'));
        AppLogger.log('tts', 'playing bell sound');
      } catch (error) {
        AppLogger.log('tts', 'bell playback failed: $error');
      }
      return;
    }

    final previous = _bellDone;
    if (previous != null && !previous.isCompleted) previous.complete();

    final completer = Completer<void>();
    _bellDone = completer;
    StreamSubscription<void>? subscription;
    try {
      await _player.stop();
      subscription = _player.onPlayerComplete.listen((_) {
        if (!completer.isCompleted) completer.complete();
      });
      await _player.play(AssetSource('bell_sound.wav'));
      AppLogger.log('tts', 'playing bell sound, waiting finish');
      await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => AppLogger.log('tts', 'bell wait timeout'),
      );
    } catch (error) {
      AppLogger.log('tts', 'bell playback failed: $error');
      if (!completer.isCompleted) completer.complete();
    } finally {
      await subscription?.cancel();
      if (identical(_bellDone, completer)) _bellDone = null;
    }
  }

  static Future<void> test() async {
    await speak('语音测试，课铃已就绪，上课时间到了。');
  }

  static Future<void> stop() async {
    final pending = _bellDone;
    if (pending != null && !pending.isCompleted) pending.complete();
    try {
      await _tts.stop();
    } catch (_) {}
    try {
      await _player.stop();
    } catch (_) {}
  }
}