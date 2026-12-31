import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/read/pages/reader_page.dart';

typedef _Reader = ({ui.FlutterView view, String route, Object extra});

/// Windows 只创建一个附加视图，换书时替换阅读器，不重新启动 Flutter 或打开数据库。
abstract final class ReaderWindow {
  static const channel = MethodChannel('komga/window');
  static final _current = ValueNotifier<_Reader?>(null);
  static final _snapshot = SnapshotController();
  static final navigator = GlobalKey<NavigatorState>();
  static bool get open => _current.value != null;
  static bool get enabled => Platform.isWindows && GlobalConstant.instance.separateReader;
  static bool contains(BuildContext context) => open && View.of(context) == _current.value!.view;
  static final focused = ValueNotifier(false);
  static Future<void>? _closing;

  // SmartDialog 只有一个全局宿主，副窗口的提示交给自己的 Navigator。
  static void notice(String message, {NotifyType? type, BuildContext? context, ui.FlutterView? origin}) {
    final source = context == null ? origin : View.of(context);
    final overlay = source == null || source == _current.value?.view ? navigator.currentState?.overlay : null;
    if (overlay == null) {
      if (type == null) {
        SmartDialog.showToast(message);
      } else {
        SmartDialog.showNotify(msg: message, notifyType: type);
      }
      return;
    }
    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: ActionNotice(message, type: type),
        ),
      ),
    );
    overlay.insert(entry);
    Timer(const Duration(seconds: 2), () {
      entry.remove();
      entry.dispose();
    });
  }

  static OverlayEntry? _busy;
  static WidgetBuilder? _progress;
  static void refreshProgress(WidgetBuilder progress) {
    _progress = progress;
    _busy?.markNeedsBuild();
  }

  static Future<void> Function() loading(BuildContext context, String message, {VoidCallback? onDismiss}) {
    if (!contains(context)) {
      SmartDialog.showLoading(msg: message, onDismiss: onDismiss);
      return () async {
        await SmartDialog.dismiss(status: SmartStatus.loading);
      };
    }
    final entry = OverlayEntry(
      builder: (context) => Material(
        color: Colors.black54,
        child: Center(child: _progress?.call(context) ?? ActionLoadingView(message)),
      ),
    );
    _busy = entry;
    navigator.currentState!.overlay!.insert(entry);
    return () async {
      entry.remove();
      entry.dispose();
      if (_busy == entry) {
        _busy = null;
        _progress = null;
      }
    };
  }

  static bool get loadingInReader => _busy != null;

  // 所有窗口最小化时 Flutter 暂停调度，翻页提交和卸载仍各自需要完成当前帧。
  static Future<void> get endOfFrame {
    final binding = WidgetsBinding.instance;
    if (Platform.isWindows && !binding.framesEnabled) binding.scheduleForcedFrame();
    return binding.endOfFrame;
  }

  static void init() {
    channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'readerActive':
          if (!open) return;
          final active = call.arguments as bool;
          _snapshot.allowSnapshotting = active;
          focused.value = active;
        case 'closeRequested':
          await close();
          if (call.arguments == true) await channel.invokeMethod<void>('close');
      }
    });
  }

  static Future<bool> show(String route, Object extra) async {
    await _closing;
    var view = _current.value?.view;
    if (view != null) {
      await WindowCaption.beforeClose?.call();
      navigator.currentState?.popUntil((route) => route.isFirst);
    }
    if (!_snapshot.allowSnapshotting) {
      // WebView2 的外部纹理会带动两个视图重绘，在加载网页前先缓存静止的主窗口。
      _snapshot.allowSnapshotting = true;
      await endOfFrame;
    }
    if (view == null) {
      try {
        final dispatcher = ui.PlatformDispatcher.instance;
        final id = await channel.invokeMethod<int>('createReader', dispatcher.engineId);
        view = dispatcher.views.where((v) => v.viewId == id).firstOrNull;
        if (view == null) await channel.invokeMethod<void>('destroyReader');
      } on PlatformException catch (e) {
        debugPrint('独立阅读窗口不可用：$e');
      } on MissingPluginException {
        // 未更新 Windows 启动器时仍可使用当前窗口。
      }
      if (view == null) {
        _snapshot.allowSnapshotting = false;
        return false;
      }
    }
    final active = await channel.invokeMethod<bool>('activateReader') ?? false;
    focused.value = active;
    _snapshot.allowSnapshotting = active;
    _current.value = (view: view, route: route, extra: extra);
    return true;
  }


  static Future<void> close() => _closing ??= _close().whenComplete(() => _closing = null);

  static Future<void> _close() async {
    if (!open) return;
    try {
      await WindowCaption.beforeClose?.call();
    } finally {
      _current.value = null;
      _snapshot.allowSnapshotting = false;
      focused.value = false;
      // 先让 BlocProvider、WebView 和纹理退出组件树，再释放原生视图。
      await endOfFrame;
      await channel.invokeMethod<void>('destroyReader');
    }
  }

  static Widget anchor(Widget main, ThemeData light, ThemeData dark, List<LocalizationsDelegate<dynamic>> delegates) {
    if (!Platform.isWindows) return main;
    return ValueListenableBuilder(
      valueListenable: _current,
      child: SnapshotWidget(controller: _snapshot, autoresize: true, child: main),
      builder: (_, reader, library) => ViewAnchor(
        view: reader == null
            ? null
            : View(
                view: reader.view,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: light,
                  darkTheme: dark,
                  locale: const Locale('zh', 'CH'),
                  supportedLocales: const [Locale('zh', 'CH')],
                  localizationsDelegates: delegates,
                  navigatorKey: navigator,
                  builder: (context, child) => WindowCaption.host(context, child!, readerRoute: reader.route),
                  home: CallbackShortcuts(
                    key: ObjectKey(reader.extra),
                    bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
                    child: Focus(
                      autofocus: true,
                      child: readerPage(reader.extra),
                    ),
                  ),
                ),
              ),
        child: library!,
      ),
    );
  }
}
