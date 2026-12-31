import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show Theme;
import 'package:komga_reader/common/ui/book_theme.dart';

/// 在开页时选择转场，主题切换不替换已在栈中的页面。
class DetailPage<T> extends CupertinoPage<T> {
  final bool series;
  const DetailPage({required super.child, super.key, this.series = false});

  @override
  Route<T> createRoute(BuildContext context) {
    final theme = BookTheme.of(context);
    if (MediaQuery.disableAnimationsOf(context)) {
      return super.createRoute(context);
    }
    return _PickupRoute<T>(this, theme);
  }

  // 缩放层常驻，避免转场开始时重新挂载来源页，丢掉已绘制的背景快照。
  static final _flights = Expando<ProxyAnimation>();
  static ProxyAnimation _flightFor(Route<dynamic> route) => _flights[route] ??= ProxyAnimation();

  static final _retreat = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: .97).chain(CurveTween(curve: Curves.easeInOut)), weight: 66),
    TweenSequenceItem(tween: Tween(begin: .97, end: 1.0), weight: 34),
  ]);

  static bool blurVisible(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_SourceGlass>()?.enabled ?? true;

  // 路由切换只重建外层。详情进度 ≥ .72 时已完全不透明，返回时先恢复来源页，
  // 再恢复玻璃，最后才露出来源页。侧滑随时可能露出底页，必须全程绘制。
  static Widget backdrop(Widget child) => Builder(
    builder: (context) {
      final route = ModalRoute.of(context);
      if (route == null) return child;
      final flight = _flightFor(route);
      final gesture = Navigator.of(context).userGestureInProgressNotifier;
      return ColoredBox(
        color: BookTheme.of(context).paper(Theme.brightnessOf(context) == Brightness.dark),
        child: AnimatedBuilder(
          animation: Listenable.merge([flight, gesture]),
          child: ScaleTransition(scale: _retreat.animate(flight), child: child),
          builder: (_, page) {
            final t = gesture.value ? 0.0 : flight.value;
            return _SourceGlass(
              enabled: t < .78,
              child: Opacity(opacity: t < .93 ? 1 : 0, child: page),
            );
          },
        ),
      );
    },
  );

  static BookTheme? flightTheme(BuildContext context) {
    final route = ModalRoute.of(context);
    return route is _PickupRoute ? route.theme : null;
  }

  static Animation<double>? entranceAnimation(BuildContext context) {
    final route = ModalRoute.of(context);
    return route is _PickupRoute ? route.entrance : null;
  }
}

class _SourceGlass extends InheritedWidget {
  final bool enabled;
  const _SourceGlass({required this.enabled, required super.child});

  @override
  bool updateShouldNotify(_SourceGlass oldWidget) => enabled != oldWidget.enabled;
}

class _PickupRoute<T> extends PageRoute<T> with CupertinoRouteTransitionMixin<T> {
  final BookTheme theme;
  _PickupRoute(DetailPage<T> page, this.theme) : super(settings: page);

  @override
  Widget buildContent(BuildContext context) => (settings as DetailPage<T>).child;
  @override
  bool get maintainState => true;
  @override
  String? get title => null;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 460);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 360);

  // 手势返回时整页随手指平移，来源页保持原尺寸，封面和资料保持可见。
  late final entrance = Animation<double>.fromValueListenable(animation!, transformer: (t) => popGestureInProgress ? 1.0 : t);
  ProxyAnimation? _source;

  void _detachSource() {
    // 快速返回再进详情时，来源页可能已经由下一次转场接管。
    final source = _source;
    if (source != null && source.parent == controller!.view) source.parent = kAlwaysDismissedAnimation;
  }

  @override
  void didChangePrevious(Route<dynamic>? previousRoute) {
    super.didChangePrevious(previousRoute);
    _detachSource();
    _source = previousRoute == null ? null : DetailPage._flightFor(previousRoute);
    // Hero 离屏测量时会把 animation 临时置为 1，来源页只跟随真实转场进度。
    _source?.parent = controller!.view;
  }

  @override
  void dispose() {
    _detachSource();
    super.dispose();
  }

  @override
  DelegatedTransitionBuilder get delegatedTransition => _recede;

  Widget? _recede(
    BuildContext context,
    Animation<double> animation,
    Animation<double> next,
    bool allowSnapshotting,
    Widget? child,
  ) => popGestureInProgress
      ? CupertinoPageTransition.delegatedTransition(context, animation, next, allowSnapshotting, child)
      : child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // 保留 Cupertino 的边缘返回手势和下一层页面的转场，普通进出只让封面移动。
    final swipe = popGestureInProgress;
    return super.buildTransitions(
      context,
      swipe ? animation : kAlwaysCompleteAnimation,
      secondaryAnimation,
      FadeTransition(
        opacity: swipe
            ? kAlwaysCompleteAnimation
            : animation.drive(CurveTween(curve: const Interval(.26, .72, curve: Curves.easeInOut))),
        child: child,
      ),
    );
  }
}
