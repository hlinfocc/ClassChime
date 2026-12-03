import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'app_clock.dart';

/// 一次时间同步的结果。
class TimeSyncResult {
  const TimeSyncResult({
    required this.success,
    required this.server,
    required this.diff,
    required this.applied,
    required this.message,
    this.serverUtc,
  });

  /// 是否成功获取到 NTP 时间。
  final bool success;

  /// 使用的 NTP 服务器地址。
  final String server;

  /// NTP 返回的时间（UTC）。
  final DateTime? serverUtc;

  /// NTP 时间 - 本地时间。
  final Duration diff;

  /// 是否采用了 NTP 时间（偏差超过阈值）。
  final bool applied;

  /// 面向界面的结果描述。
  final String message;
}

/// 基于 UDP(123) 的极简 NTP 客户端。
class NtpService {
  static const int _port = 123;
  static const int _packetSize = 48;
  // 1900-01-01 到 1970-01-01 的秒数。
  static const int _ntpEpochOffset = 2208988800;

  /// 查询 [host] 的当前 UTC 时间，失败返回 null。
  static Future<DateTime?> query(
    String host, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;
    try {
      final addresses = await InternetAddress.lookup(host).timeout(timeout);
      if (addresses.isEmpty) return null;
      final target = addresses.firstWhere(
        (a) => a.type == InternetAddressType.IPv4,
        orElse: () => addresses.first,
      );

      final bindAddress = target.type == InternetAddressType.IPv6
          ? InternetAddress.anyIPv6
          : InternetAddress.anyIPv4;
      socket = await RawDatagramSocket.bind(bindAddress, 0);
      final completer = Completer<DateTime?>();

      subscription = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket?.receive();
        if (datagram == null) return;
        final data = datagram.data;
        if (data.length < _packetSize) return;
        final seconds = _readUint32(data, 40);
        if (seconds == 0) return;
        final fraction = _readUint32(data, 44);
        final millis = (fraction * 1000) ~/ 0x100000000;
        final serverMs = (seconds - _ntpEpochOffset) * 1000 + millis;
        final utc = DateTime.fromMillisecondsSinceEpoch(serverMs, isUtc: true);
        if (!completer.isCompleted) completer.complete(utc);
      });

      final packet = Uint8List(_packetSize);
      packet[0] = 0x1B; // LI=0、VN=3、Mode=3（客户端）
      socket.send(packet, target, _port);

      return await completer.future.timeout(timeout, onTimeout: () => null);
    } catch (_) {
      return null;
    } finally {
      if (subscription != null) {
        await subscription.cancel();
      }
      socket?.close();
    }
  }

  static int _readUint32(List<int> data, int offset) {
    return (data[offset] << 24) |
        (data[offset + 1] << 16) |
        (data[offset + 2] << 8) |
        data[offset + 3];
  }
}

/// 时间同步：查询 NTP、判断与本地是否一致，并（必要时）应用到 [AppClock]。
class TimeSyncService {
  /// 视为「一致」的允许偏差，超过则采用 NTP 时间。
  static const Duration _threshold = Duration(seconds: 2);

  static Future<TimeSyncResult> sync(String host) async {
    final server = host.trim().isEmpty ? 'ntp.aliyun.com' : host.trim();
    final serverUtc = await NtpService.query(server);

    if (serverUtc == null) {
      return TimeSyncResult(
        success: false,
        server: server,
        diff: Duration.zero,
        applied: false,
        message: '同步失败：无法连接 $server',
      );
    }

    final diff = serverUtc.difference(DateTime.now().toUtc());
    final consistent = diff.abs() <= _threshold;
    if (consistent) {
      AppClock.reset();
    } else {
      AppClock.applyOffset(diff);
    }

    final human = _formatDiff(diff);
    return TimeSyncResult(
      success: true,
      server: server,
      serverUtc: serverUtc,
      diff: diff,
      applied: !consistent,
      message: consistent
          ? '本地时间与 NTP 一致（偏差 $human）'
          : '已采用 NTP 时间（本地偏差 $human）',
    );
  }

  static String _formatDiff(Duration diff) {
    final ms = diff.inMilliseconds;
    final sign = ms >= 0 ? '+' : '-';
    final abs = ms.abs();
    if (abs < 1000) return '$sign${abs}ms';
    return '$sign${(abs / 1000).toStringAsFixed(1)}s';
  }
}