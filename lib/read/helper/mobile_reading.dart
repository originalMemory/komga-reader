import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/platform_value.dart';

/// 连续换卷会替换路由，屏幕设置和计时保留到离开阅读器。
class MobileReading extends NavigatorObserver with WidgetsBindingObserver {
  static final instance = MobileReading._();
  MobileReading._();

  static const _channel = MethodChannel('komga/reader');
  Route<dynamic>? _reader;
  double? brightness;
  DateTime? deadline;
  Timer? _timer;

  bool get _expired => deadline != null && !deadline!.isAfter(DateTime.now());

  // 退出动画中旧页面仍然 mounted，此时不能再用它替换栈顶页面。
  static bool canContinue(Route<dynamic>? source) =>
      isDesktop || (source != null && source == instance._reader && source.isCurrent && !instance._expired);

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute.settings is! Page) return;
    final name = topRoute.settings.name;
    if (name == Routes.epubReader || name == Routes.mangaReader) {
      if (_reader == null) {
        WidgetsBinding.instance.addObserver(this);
        applyScreen();
      }
      _reader = topRoute;
    } else if (_reader != null) {
      WidgetsBinding.instance.removeObserver(this);
      _reader = null;
      setTimer(null);
      brightness = null;
      _restore();
    }
  }

  Future<double> currentBrightness() async =>
      brightness ?? (await _channel.invokeMethod<double>('screenBrightness'))!.clamp(0.01, 1.0);

  void applyScreen() {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    _channel.invokeMethod<void>('readingScreen', {'awake': GlobalConstant.instance.keepScreenOn, 'brightness': brightness});
  }

  void _restore() => _channel.invokeMethod<void>('readingScreen', {'awake': false});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _restore();
    } else if (_expired) {
      _finish();
    } else {
      applyScreen();
    }
  }

  void setTimer(int? minutes) {
    _timer?.cancel();
    deadline = null;
    if (minutes == null) return;
    final duration = Duration(minutes: minutes);
    deadline = DateTime.now().add(duration);
    _timer = Timer(duration, _finish);
  }

  void _finish() {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    final reader = _reader;
    if (reader == null || !reader.isActive) return;
    setTimer(null);
    SmartDialog.dismiss<void>(status: SmartStatus.loading);
    SmartDialog.dismiss<void>(status: SmartStatus.allDialog);
    navigator!.popUntil((route) => route == reader);
    navigator!.pop();
    SmartDialog.showToast('睡前计时结束，已退出阅读');
  }
}
