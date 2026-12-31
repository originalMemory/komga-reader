import 'package:material_ui/material_ui.dart';

/// 只用于控件和浮层，首页分镜和翻页各自计时。
abstract final class UiMotion {
  static const press = Duration(milliseconds: 80);
  static const quick = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 200);
  static const enter = Duration(milliseconds: 240);

  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  static AnimationStyle dialog(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: standard,
          curve: Curves.easeOutCubic,
          reverseCurve: Interval(.25, 1, curve: Curves.easeIn),
        );

  // 只切换离散状态。滑杆和连续进度直接显示当前值。
  static Widget swap(BuildContext context, Object value, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: quick,
      switchInCurve: Curves.easeOut,
      child: KeyedSubtree(key: ValueKey(value), child: child),
    );
  }
}
