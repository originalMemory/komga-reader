import 'dart:ui' show ImageFilter;
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_inappwebview/flutter_inappwebview.dart' show PlatformInAppWebViewController;
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/book_path.dart';
import 'package:komga_reader/common/helper/komga_progress_reporter.dart';
import 'package:komga_reader/common/ui/app_lifecycle.dart';

import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/ui/title_bar.dart';

import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/landscape.dart' show configureRefreshIndicators;
import 'package:komga_reader/common/ui/reader_theme.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/router/app_router.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  configureRefreshIndicators();
  PlatformInAppWebViewController.debugLoggingSettings.enabled = false;
  SmartDialog.config.loading = SmartConfigLoading(
    maskWidget: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Builder(
        builder: (context) => ColoredBox(
          color: Theme.of(context).colorScheme.scrim.withValues(alpha: .68),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
  try {
    await initAppDataDirectory('reader');
    await Hive.initFlutter(appDataDirectory.path);
    await GlobalConstant.instance.setup();
    if (Platform.isMacOS) await GlobalConstant.instance.restoreMacLogin('reader');
  } catch (error, stackTrace) {
    if (kDebugMode) debugPrint('应用数据初始化失败: $error\n$stackTrace');
    // 初始化失败也要绘制首帧，否则 Windows 窗口会一直隐藏。
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: readerTheme(Brightness.light, BookTheme.jade),
        darkTheme: readerTheme(Brightness.dark, BookTheme.jade),
        builder: (context, child) => WindowCaption.host(context, child!),
        home: Scaffold(
          body: WindowCaption.wrap(
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: SelectableText(
                      '应用启动失败\n\n无法初始化应用数据。请检查数据目录的读写权限，确认没有其他进程占用，然后重启应用。\n\n$error',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }
  if (isDesktop) {
    const channel = BookAgent.localChannel;
    final initial = Platform.isMacOS ? await channel.invokeMethod<String>('initialPath') : null;
    final path = initial ?? args.where(isLocalBookPath).firstOrNull;
    AppRouter.initialBookPath = path;
    // 后续文件交给已挂载的窗口，首个文件由初始路由处理。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      channel.setMethodCallHandler((call) async {
        final context = AppRouter.navigator?.context;
        if (call.method == 'open' && context != null) await BookAgent.instance.openLocalBook(context, call.arguments as String);
      });
    });
    if (Platform.isWindows) ReaderWindow.init();
    if (path != null && WindowCaption.enabled) {
      if (ReaderWindow.enabled) {
        await ReaderWindow.channel.invokeMethod<void>('useReaderPlacement');
      } else {
        await WindowCaption.beginReading();
      }
    }
  }
  if (AppRouter.initialBookPath == null) {
    unawaited(KomgaProgressReporter.flushPending());
  }
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver, AppLifecycle<MyApp> {
  @override
  void onAppResumed() {
    final alreadyResumed = isResumed;
    super.onAppResumed();
    if (alreadyResumed || AppRouter.initialBookPath != null) return;
    unawaited(KomgaProgressReporter.flushPending());
  }

  @override
  Widget build(BuildContext context) {
    final style = GlobalConstant.instance.bookTheme;
    return AdaptiveTheme(
      light: readerTheme(Brightness.light, style),
      dark: readerTheme(Brightness.dark, style),
      initial: AdaptiveThemeMode.light,
      builder: (theme, darkTheme) {
        const delegates = <LocalizationsDelegate<dynamic>>[
          GlobalCupertinoLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ];
        final library = MaterialApp.router(
          debugShowCheckedModeBanner: false,
          locale: const Locale('zh', 'CH'),
          localizationsDelegates: delegates,
          supportedLocales: const [Locale('zh', 'CH')],
          title: WindowCaption.appTitle,
          theme: theme,
          darkTheme: darkTheme,
          routerConfig: AppRouter.router,
          builder: FlutterSmartDialog.init(
            loadingBuilder: ActionLoadingView.new,
            toastBuilder: ActionNotice.new,
            notifyStyle: FlutterSmartNotifyStyle(
              successBuilder: (msg) => ActionNotice(msg, type: NotifyType.success),
              warningBuilder: (msg) => ActionNotice(msg, type: NotifyType.warning),
              alertBuilder: (msg) => ActionNotice(msg, type: NotifyType.alert),
              errorBuilder: (msg) => ActionNotice(msg, type: NotifyType.error),
              failureBuilder: (msg) => ActionNotice(msg, type: NotifyType.failure),
            ),
            builder: (ctx, child) => WindowCaption.host(ctx, child!, router: AppRouter.router),
          ),
        );
        return ReaderWindow.anchor(library, theme, darkTheme, delegates);
      },
    );
  }
}
