import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// @author wuhoubo
/// @createdOn 2021/04/13

mixin AppLifecycle<T extends StatefulWidget> on State<T>, WidgetsBindingObserver {
  bool isResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @nonVirtual
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isDesktop = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.linux);
    switch (state) {
      case AppLifecycleState.resumed:
        onAppResumed();
        break;
      case AppLifecycleState.paused:
        if (isResumed) {
          onAppPaused();
        }
        break;
      case AppLifecycleState.inactive:
        if (isResumed) {
          onAppInactive();
          // 桌面端失去焦点不会进入 paused，复用阅读暂停逻辑。
          if (isDesktop) {
            onAppPaused();
          }
        }
        break;
      case AppLifecycleState.detached:
        onAppDetached();
        break;
      case AppLifecycleState.hidden:
        if (isDesktop && isResumed) {
          onAppPaused();
        }
        break;
    }
  }

  /// Derived from [AppLifecycleState.resumed]
  @mustCallSuper
  void onAppResumed() {
    isResumed = true;
  }

  /// 移动端 paused，或桌面端 inactive / hidden；恢复至 resumed 前只调用一次。
  @mustCallSuper
  void onAppPaused() {
    isResumed = false;
  }

  /// Derived from [AppLifecycleState.inactive]
  void onAppInactive() {}

  /// Derived from [AppLifecycleState.detached]
  void onAppDetached() {}

  @override
  void didChangeMetrics() => onMetricsChanged();

  void onMetricsChanged() {}
}
