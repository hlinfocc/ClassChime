import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'app_state.dart';
import 'pages/splash_page.dart';
import 'services/app_logger.dart';
import 'services/notify_service.dart';
import 'services/storage_service.dart';
import 'services/tray_service.dart';
import 'services/tts_service.dart';
import 'theme.dart';

Future<void> main() async {
  AppLogger.init();
  AppLogger.log('main', 'program start');

  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      FlutterError.onError = (details) {
        AppLogger.log(
          'FlutterError',
          '${details.exceptionAsString()}\n${details.stack}',
        );
        FlutterError.presentError(details);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        AppLogger.log('platform', '$error\n$stack');
        return true;
      };
      await _bootstrap();
    },
    (error, stack) {
      AppLogger.log('zone', '$error\n$stack');
    },
  );
}

Future<void> _bootstrap() async {
  AppLogger.log('step', 'window ensureInitialized');
  await windowManager.ensureInitialized();

  AppLogger.log('step', 'storage init');
  final storage = await StorageService.init();
  final appState = AppState(storage);

  AppLogger.log('step', 'appState init');
  await appState.init();

  AppLogger.log('step', 'notify init');
  await NotifyService.init().timeout(
    const Duration(seconds: 4),
    onTimeout: () => AppLogger.log('notify', 'init timeout'),
  );

  AppLogger.log('step', 'tts init');
  await TtsService.init().timeout(
    const Duration(seconds: 5),
    onTimeout: () => AppLogger.log('tts', 'init timeout'),
  );

  AppLogger.log('step', 'window show');
  const windowOptions = WindowOptions(
    size: Size(1000, 700),
    minimumSize: Size(860, 600),
    center: true,
    backgroundColor: Color(0xFFF2F5FB),
    title: '课铃',
    titleBarStyle: TitleBarStyle.normal,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.setPreventClose(true);
    await windowManager.show();
    await windowManager.focus();
  });

  windowManager.addListener(
    AppWindowListener(
      onHide: () {
        AppLogger.log('window', 'close requested -> hide to tray');
        unawaited(windowManager.hide());
      },
    ),
  );

  AppLogger.log('step', 'tray init');
  await TrayService.instance.init(
    onShow: () async {
      await windowManager.show();
      await windowManager.focus();
    },
    onToggle: appState.toggleBells,
    onExit: () async {
      await TrayService.instance.destroy();
      await windowManager.destroy();
      exit(0);
    },
    running: appState.isRunning,
  );

  appState.addListener(() {
    TrayService.instance.updateRunning(appState.isRunning);
  });

  AppLogger.log('step', 'runApp');
  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: const ClassChimeApp(),
    ),
  );
  AppLogger.log('step', 'runApp returned');
}

class ClassChimeApp extends StatelessWidget {
  const ClassChimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '课铃',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      home: const SplashPage(),
    );
  }
}