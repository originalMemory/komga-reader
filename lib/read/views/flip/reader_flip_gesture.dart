import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/read/views/flip/spread_flip_painter.dart';
import 'package:komga_reader/read/views/flip/enums.dart';
import 'package:komga_reader/read/views/flip/page_flip_painter.dart';

class ReaderFlipGesture extends StatefulWidget {
  static Rect centerRect(Size size) =>
      Rect.fromCenter(center: size.center(Offset.zero), width: size.width / 3, height: size.height / 3);

  final List<Widget> Function(GlobalKey prevPageKey, GlobalKey curPageKey, GlobalKey nextPageKey) buildBooks;
  final FlipAnimType flipType;
  final VoidCallback? showOverlay;
  final bool isShowingOverlay;
  final bool textMode;
  final bool spread;
  final bool rtl;
  final Map<GlobalKey, List<Rect>>? imageBounds;
  final GlobalKey? paperKey;
  final bool Function()? intercept;
  final Future<bool>? Function(Offset)? hitsMedia;
  final Future<bool> Function(Offset)? handleTap;
  final bool Function()? canSwitchToNextPage;
  final VoidCallback? onNextPageOverflow;
  final ValueChanged<Future<void>> trackTurn;
  final VoidCallback switchToNextPage;
  final VoidCallback switchToPrevPage;
  final Future<bool> Function(
    bool forward,
    void Function(ui.Image current, ui.Image target, bool cached) onStart,
    ValueChanged<ui.Image> onTarget,
    bool Function() takeNext,
  )?
  prepareTurn;
  final VoidCallback? cancelTurn;
  final Future<bool> Function(bool forward)? prepareTextSpread;

  const ReaderFlipGesture({
    super.key,
    required this.buildBooks,
    required this.flipType,
    this.showOverlay,
    required this.isShowingOverlay,
    this.textMode = false,
    this.spread = false,
    this.rtl = false,
    this.imageBounds,
    this.paperKey,
    this.intercept,
    this.hitsMedia,
    this.handleTap,
    this.canSwitchToNextPage,
    this.onNextPageOverflow,
    required this.trackTurn,
    required this.switchToNextPage,
    required this.switchToPrevPage,
    this.prepareTurn,
    this.cancelTurn,
    this.prepareTextSpread,
  });

  @override
  State<ReaderFlipGesture> createState() => ReaderFlipGestureState();
}

class ReaderFlipGestureState extends State<ReaderFlipGesture> with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(vsync: this);
  late final _keys = List.generate(3, (_) => GlobalKey());
  Future<bool>? _webTurn;
  bool _checkingTap = false;
  bool _waitingForSpread = false;
  bool get _waitingForTurn => _checkingTap || _webTurn != null || _waitingForSpread;
  PointerDownEvent? _waitingDown;
  int _queuedTurns = 0;
  ui.Image? _currentImage;
  ui.Image? _targetImage;
  ui.Image? _placeholder;
  ui.Image? _backPaper;
  PageFlipBounds? _pageBounds;
  List<Rect>? _currentBounds;
  List<Rect>? _targetBounds;
  bool _committed = false;
  bool _webTap = false;
  Duration get _tapDuration => Duration(milliseconds: _turnSheet ? 510 : 360);
  static const _lead = .18;
  static const _tapCurve = Curves.easeInOutCubic;
  static final _edge = _tapCurve.transform(_lead);
  double? _catchUpFrom;
  FlipDirection? _direction;
  int? _pointer;
  int _mangaPointers = 0;
  late Offset _start;
  late Offset _drag;
  late double _dragWidth;
  late VelocityTracker _velocity;
  double _tilt = 0;
  double? _middleY;
  Size get _size => context.size!;

  @override
  void dispose() {
    _releaseImages();
    _progress.dispose();
    super.dispose();
  }

  void _releaseImages() {
    _currentImage?.dispose();
    _targetImage?.dispose();
    _currentImage = _targetImage = null;
    _pageBounds = null;
    _currentBounds = _targetBounds = null;
    _backPaper?.dispose();
    _backPaper = null;
    _placeholder?.dispose();
    _placeholder = null;
  }

  ui.Image? _capture(GlobalKey key) {
    final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    return boundary?.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
  }

  void _captureBackPaper() {
    if (widget.flipType == FlipAnimType.simulation && widget.paperKey != null) {
      _backPaper = _capture(widget.paperKey!);
    }
  }

  bool get _turnSheet => widget.spread && widget.flipType == FlipAnimType.simulation;

  // 手势和绘制使用物理方向，只有选取页码、提交翻页时转换为阅读顺序。
  bool get _leftward => _direction == FlipDirection.leftward;
  bool get _advancing => _leftward != widget.rtl;
  bool get _atEnd => _advancing && !(widget.canSwitchToNextPage?.call() ?? true);

  Future<void> _begin(FlipDirection direction, Offset point, {bool drag = false}) async {
    if (_progress.isAnimating) {
      // 只有下一次翻页真正开始时才接管上一张已提交的目标图。
      final reuse = _committed ? _targetImage : null;
      if (_committed) _targetImage = null;
      _finish();
      _currentImage = reuse;
    }
    _direction = direction;
    if (drag) _dragWidth = _size.width;
    final y = point.dy / _size.height;
    _tilt = y < 1 / 3
        ? 0.46
        : y > 2 / 3
        ? -0.46
        : 0;
    _middleY = drag && _tilt == 0 && !widget.spread && widget.flipType == FlipAnimType.simulation ? point.dy : null;
    if (widget.prepareTurn != null && !_atEnd) {
      _webTap = !drag;
      _webTurn = _prepareWebTurn(_advancing);
      if (!drag) return _settle(true);
      return;
    }
    final pointer = _pointer;
    // 有待绘制的帧时，等 RepaintBoundary 完成绘制后再截图。
    if (widget.prepareTurn == null && WidgetsBinding.instance.hasScheduledFrame) {
      await ReaderWindow.endOfFrame;
      if (!mounted || pointer != _pointer || _direction != direction || _waitingForSpread) return;
    }
    if (!_atEnd && (drag || !MediaQuery.disableAnimationsOf(context))) _capturePages();
    if (!drag) {
      return _settle(true);
    } else {
      _updateDrag();
    }
  }

  Future<bool> _prepareWebTurn(bool forward) {
    return widget.prepareTurn!(
      forward,
      (current, target, cached) {
        _captureBackPaper();
        setState(() {
          _currentImage = current;
          if (cached) {
            _targetImage = target;
          } else {
            _placeholder = target;
          }
        });
        if (_webTap) {
          if (MediaQuery.disableAnimationsOf(context)) return;
          final end = _targetImage == null ? _lead : 1.0;
          _progress.animateTo(end, duration: _tapDuration * end);
        } else if (_pointer != null) {
          _updateDrag();
        }
      },
      (target) {
        _placeholder!.dispose();
        setState(() {
          _targetImage = target;
          _placeholder = null;
        });
        if (_pointer == null || _travel <= _edge) return;
        if (MediaQuery.disableAnimationsOf(context)) {
          _progress.value = _travel;
          return;
        }
        // 未命中时，追赶期间仍以手指的最新位置为终点。
        _catchUpFrom = _progress.value;
        _progress.value = 0;
        _progress.animateTo(1, duration: const Duration(milliseconds: 80), curve: Curves.easeOut).then((_) {
          _catchUpFrom = null;
          _progress.value = _travel;
        });
      },
      () {
        if (!_webSpread || !_webTap || _queuedTurns.sign != (forward ? 1 : -1)) return false;
        _queuedTurns -= _queuedTurns.sign;
        return true;
      },
    );
  }

  Future<bool> _capturePendingSpread() async {
    if (!await widget.prepareTextSpread!(_advancing) || !mounted) return false;
    if (MediaQuery.disableAnimationsOf(context)) return true;
    await ReaderWindow.endOfFrame;
    if (!mounted) return false;
    _capturePages();
    return _targetImage != null;
  }

  void _capturePages() {
    final key = _keys[_advancing ? 2 : 0];
    if (widget.imageBounds case final bounds?) {
      final from = bounds[_keys[1]], to = bounds[key];
      if (from == null || to == null || from.any((r) => r.isEmpty) || to.any((r) => r.isEmpty)) return;
      // 单张跨页图不能沿中缝切开，切换到整幅翻页。
      if (_turnSheet && from.length == 2 && to.length == 2) {
        _currentBounds = from;
        _targetBounds = to;
      } else {
        Rect area(List<Rect> rects) => rects.length == 1 ? rects.first : rects.first.expandToInclude(rects.last);
        final front = area(_leftward ? from : to);
        final under = area(_leftward ? to : from);
        _dragWidth = widget.flipType == FlipAnimType.slide ? front.expandToInclude(under).width : front.width;
        _pageBounds = (front: front, under: under, travel: _dragWidth);
      }
    }
    final target = _capture(key);
    if (target == null) return;
    final current = _currentImage ?? _capture(_keys[1]);
    if (current == null) {
      target.dispose();
      return;
    }
    _captureBackPaper();
    _currentImage = current;
    _targetImage = target;
  }

  void _finish() {
    _committed = false;
    _direction = null;
    _webTap = false;
    _queuedTurns = 0;
    _releaseImages();
    _progress.reset();
  }

  Future<void> _settle(bool complete, {double speed = 0}) async {
    if (_catchUpFrom != null) {
      _progress.value = _visibleProgress;
      _catchUpFrom = null;
    }
    Future<void>? release;
    if (_webTurn != null && !complete) {
      _webTurn = null;
      widget.cancelTurn!();
    } else if (_webTurn != null) {
      // 两张图都在时，松手动画与真实网页切换并行。
      if (!_webTap && _targetImage != null && !MediaQuery.disableAnimationsOf(context)) {
        release = _animateDrag(1, speed);
      }
      final ready = await _webTurn!;
      if (!mounted) return;
      _webTurn = null;
      if (!ready) {
        _finish();
        return;
      }
    }
    if (complete) {
      if (_atEnd) {
        _finish();
        widget.onNextPageOverflow?.call();
        return;
      }
      if (widget.prepareTextSpread != null && _targetImage == null) {
        _waitingForSpread = true;
        final ready = await _capturePendingSpread();
        if (!mounted) return;
        _waitingForSpread = false;
        if (!ready) {
          _finish();
          return;
        }
      }
      _commitTurn();
      if (_queuedTurns != 0) return _continueTurn();
    }

    // 保留手指直接控制的翻动，减少动态效果时跳过自动补帧。
    if (MediaQuery.disableAnimationsOf(context)) {
      _finish();
    } else {
      unawaited(_finishAnimation(complete, speed, release));
    }
  }

  Future<void> _finishAnimation(bool complete, double speed, Future<void>? release) async {
    if (_webTap) {
      await _progress.animateTo(1, duration: _tapDuration * (1 - _progress.value));
    } else {
      await (release ?? _animateDrag(complete ? 1 : 0, speed));
    }
    _finish();
  }

  Future<void> _continueTurn() async {
    final queued = _queuedTurns;
    _finish();
    if (!_webSpread) await ReaderWindow.endOfFrame;
    if (!mounted) return;
    _queuedTurns = queued - queued.sign;
    _autoTurn(queued > 0 ? FlipDirection.leftward : FlipDirection.rightward);
  }

  void _commitTurn() {
    final forward = _advancing;
    _committed = widget.prepareTextSpread != null || widget.imageBounds != null;
    if (widget.prepareTextSpread != null) {
      if (forward) {
        _keys.add(_keys.removeAt(0));
      } else {
        _keys.insert(0, _keys.removeLast());
      }
    }
    forward ? widget.switchToNextPage() : widget.switchToPrevPage();
  }

  Future<void> _animateDrag(double end, double speed) async {
    final distance = (end - _progress.value).abs();
    if ((_targetImage != null || _placeholder != null) && distance > 0) {
      final base = _turnSheet ? 410 : 260;
      final curve = _turnSheet ? Curves.easeInOutSine : Curves.easeInOut;
      final duration = (100 + base * distance / (1 + speed / 1800)).round();
      await _progress.animateTo(
        end,
        duration: Duration(milliseconds: duration),
        curve: _progress.value == 0 ? curve : Curves.easeOutQuad,
      );
    }
  }

  void startNextPageAnim() => _autoTurn(widget.rtl ? FlipDirection.rightward : FlipDirection.leftward);
  void startPrevPageAnim() => _autoTurn(widget.rtl ? FlipDirection.leftward : FlipDirection.rightward);

  void _autoTurn(FlipDirection direction) {
    final size = _size;
    final point = _turnSheet
        ? Offset(direction == FlipDirection.leftward ? size.width : 0, size.height * .82)
        : size.center(Offset.zero);
    _tap(direction, point);
  }

  bool get _canBegin => _direction == null || (_progress.isAnimating && _webTurn == null);
  bool get _acceptInput => _pointer == null && _canBegin;

  void _tap(FlipDirection direction, Offset point) {
    if (widget.intercept?.call() ?? false) return;
    if (_waitingForTurn) {
      final step = direction == FlipDirection.leftward ? 1 : -1;
      _queuedTurns = _webSpread ? _queuedTurns + step : step;
    } else if (_acceptInput) {
      widget.trackTurn(_begin(direction, point));
    }
  }

  static const _edgeWidth = 24.0;
  bool get _webSpread => widget.spread && widget.prepareTurn != null;
  bool get _desktopWeb => isDesktop && _webSpread;

  Future<bool>? _mediaHit;

  void _down(PointerDownEvent event) {
    // 第二指加入时，漫画缩放接管这次触摸，第一指松开也不能再翻页。
    if (widget.imageBounds != null && ++_mangaPointers > 1) {
      _pointer = null;
      if (_direction != null && !_progress.isAnimating) _finish();
      return;
    }
    final x = event.localPosition.dx;
    if (!isDesktop && x < 20) return;
    if (_desktopWeb) {
      if (event.buttons != kPrimaryButton || (x > _edgeWidth && x < _size.width - _edgeWidth)) return;
    }
    if (widget.intercept?.call() ?? false) return;
    if (_waitingForTurn && _pointer == null) {
      _waitingDown = event;
      return;
    }
    if (!_acceptInput) return;
    if (_progress.isAnimating && widget.prepareTurn != null) _finish();
    _pointer = event.pointer;
    _start = event.localPosition;
    _mediaHit = widget.hitsMedia?.call(_start);
    _velocity = VelocityTracker.withKind(event.kind)..addPosition(event.timeStamp, _start);
  }

  void _move(PointerMoveEvent event) async {
    if (event.pointer != _pointer) return;
    if (_start.dx < 20) {
      if ((event.localPosition - _start).distance >= kTouchSlop) _pointer = null;
      return;
    }
    if (_mediaHit case final hit?) {
      final blocked = await hit;
      if (event.pointer != _pointer || !mounted) return;
      _mediaHit = null;
      if (blocked) {
        _pointer = null;
        return;
      }
    }
    _velocity.addPosition(event.timeStamp, event.localPosition);
    _dragTo(event.localPosition);
  }

  void _dragTo(Offset point) {
    if (_waitingForSpread) return;
    _drag = point - _start;
    if (_canBegin && !widget.textMode) {
      if (_drag.distance < kTouchSlop) return;
      if (_drag.dx.abs() <= _drag.dy.abs() || (widget.intercept?.call() ?? false)) {
        _pointer = null;
        return;
      }
    }
    if (_canBegin) {
      _begin(_drag.dx < 0 ? FlipDirection.leftward : FlipDirection.rightward, _start, drag: true);
    } else {
      _updateDrag();
    }
  }

  double get _travel => (_leftward ? -_drag.dx : _drag.dx) / _dragWidth;

  void _updateDrag() {
    if (_middleY != null) {
      final dy = _leftward ? _drag.dy : -_drag.dy;
      _tilt = (dy / _dragWidth).clamp(-.15, .15);
    } else if (_tilt != 0) {
      final inward = _drag.dy * _tilt.sign;
      _tilt = _tilt.sign * (0.46 + inward / _size.height).clamp(.08, .68);
    }
    if (_catchUpFrom == null) {
      _progress.value = _webTurn != null && _targetImage == null ? _travel.clamp(0.0, _edge) : _travel;
    }
  }

  Future<void> _up(PointerUpEvent event) async {
    if (widget.imageBounds != null) _mangaPointers--;
    final down = _waitingDown;
    if (down != null && down.pointer == event.pointer) {
      _waitingDown = null;
      final delta = event.localPosition - down.localPosition;
      if (delta.distance < kTouchSlop && event.timeStamp - down.timeStamp < kLongPressTimeout) {
        if (!_center.contains(event.localPosition)) _tapAt(event.localPosition);
      } else if (down.localPosition.dx >= 20 && delta.dx.abs() > _size.width * .2 && delta.dx.abs() > delta.dy.abs()) {
        _tap(delta.dx < 0 ? FlipDirection.leftward : FlipDirection.rightward, down.localPosition);
      }
      return;
    }
    if (event.pointer != _pointer) return;
    _pointer = null;
    if (_mediaHit case final hit?) {
      if (await hit || !mounted) return;
    }
    if (_canBegin && (widget.intercept?.call() ?? false)) {
      _finish();
      return;
    }
    if (_canBegin) {
      final point = event.localPosition;
      final handle = widget.handleTap;
      if (handle != null) {
        _checkingTap = true;
        final handled = await handle(point).whenComplete(() => _checkingTap = false);
        if (!mounted || handled) {
          _queuedTurns = 0;
          return;
        }
      }
      _tapAt(point);
      return;
    }
    _velocity.addPosition(event.timeStamp, event.localPosition);
    _endDrag(_velocity.getVelocity().pixelsPerSecond.dx);
  }

  Rect get _center => ReaderFlipGesture.centerRect(_size);

  void _tapAt(Offset point) {
    if (!isDesktop && point.dx < 20) return;
    if (_center.contains(point)) {
      _queuedTurns = 0;
      widget.showOverlay?.call();
    } else {
      final right = point.dx >= _size.width / 2;
      final leftward = switch (isDesktop ? TapLayout.normal : GlobalConstant.instance.tapLayout) {
        TapLayout.normal => right,
        TapLayout.reversed => !right,
        TapLayout.forward => !widget.rtl,
      };
      _tap(leftward ? FlipDirection.leftward : FlipDirection.rightward, point);
    }
  }

  void _endDrag(double vx) {
    final speed = _leftward ? -vx : vx;
    final complete = speed.abs() > 400 ? speed > 0 : _travel > .2;
    final turn = _settle(complete, speed: speed.abs());
    if (complete) widget.trackTurn(turn);
  }

  void _cancel(PointerCancelEvent event) {
    if (widget.imageBounds != null) _mangaPointers--;
    if (_waitingDown?.pointer == event.pointer) _waitingDown = null;
    if (event.pointer != _pointer) return;
    _pointer = null;
    if (!_canBegin) _settle(false);
  }

  bool get _draggingText => _direction != null && !_waitingForSpread && !_progress.isAnimating;

  void _endTextDrag(DragEndDetails details) {
    if (_draggingText) _endDrag(details.primaryVelocity!);
  }

  void _cancelTextDrag() {
    if (_draggingText) _settle(false);
  }

  // 文字页在 SelectionArea 内参与手势竞争，长按获胜后不会再触发点击或翻页。
  Widget textGestures(
    Widget child, {
    required bool selecting,
    required bool Function(TapUpDetails) consumeTap,
    required VoidCallback onDragStart,
  }) {
    final enabled = !selecting && !widget.isShowingOverlay;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      supportedDevices: const {PointerDeviceKind.touch, PointerDeviceKind.stylus},
      onTapUp: enabled
          ? (details) {
              if (!consumeTap(details)) _tapAt(details.localPosition);
            }
          : null,
      onHorizontalDragStart: enabled
          ? (details) {
              onDragStart();
              _start = details.localPosition;
            }
          : null,
      onHorizontalDragUpdate: enabled
          ? (details) {
              if (_start.dx >= 20) _dragTo(details.localPosition);
            }
          : null,
      onHorizontalDragEnd: enabled ? _endTextDrag : null,
      onHorizontalDragCancel: enabled ? _cancelTextDrag : null,
      child: child,
    );
  }

  Widget _pageEdge(bool right) => Positioned(
    left: right ? null : 0,
    right: right ? 0 : null,
    width: _edgeWidth,
    top: 0,
    bottom: 0,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: !widget.textMode
          ? null
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onTapUp: (d) => _tap(right ? FlipDirection.leftward : FlipDirection.rightward, d.localPosition),
              onHorizontalDragStart: right ? (d) => _start = d.localPosition : null,
              onHorizontalDragUpdate: right ? (d) => _dragTo(d.localPosition) : null,
              onHorizontalDragEnd: right ? _endTextDrag : null,
              onHorizontalDragCancel: right ? _cancelTextDrag : null,
            ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final prefs = GlobalConstant.instance;
    final manga = widget.imageBounds != null;
    final paper = EpubBgView.paperColor(dark, prefs.epubPaper(dark, manga: manga));
    final frame = !manga && isLargeScreen(MediaQuery.sizeOf(context)) ? prefs.activeFrame : BookTheme.of(context);
    final child = AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: AnimatedBuilder(
        animation: _progress,
        child: Stack(
          children: [
            ...widget.buildBooks(_keys[0], _keys[1], _keys[2]),
            if (isDesktop && widget.spread && widget.imageBounds == null && !widget.isShowingOverlay) ...[
              _pageEdge(false),
              _pageEdge(true),
            ],
          ],
        ),
        builder: (context, pages) {
          final target = _targetImage ?? _placeholder;
          return Stack(children: [
            // 正文快照是透明的。翻页时把实页移出画面，继续排版、截图并接收连翻手势。
            FractionalTranslation(
              translation: target == null ? Offset.zero : const Offset(0, 1),
              transformHitTests: false,
              child: pages,
            ),
            if (target != null)
              Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: _buildFlip(context, target, paper, frame)))),
          ]);
        },
      ),
    );
    if (widget.textMode || widget.isShowingOverlay) return child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _cancel,
      child: child,
    );
  }

  double get _visibleProgress {
    final from = _catchUpFrom;
    if (from != null) return ui.lerpDouble(from, _travel.clamp(0.0, 1.0), _progress.value)!;
    return _webTap ? _tapCurve.transform(_progress.value) : _progress.value;
  }

  Widget _buildFlip(BuildContext context, ui.Image target, Color paper, BookTheme frame) {
    final before = _leftward ? _currentImage! : target;
    final after = _leftward ? target : _currentImage!;
    final progress = _leftward ? _visibleProgress : 1 - _visibleProgress;
    final scheme = Theme.of(context).colorScheme;
    final painter = _turnSheet && _pageBounds == null
        ? SpreadFlipPainter(
            before: before,
            after: after,
            shade: frame.shade(scheme.brightness == Brightness.dark),
            backPaper: _backPaper,
            progress: progress,
            tilt: _leftward ? _tilt : -_tilt,
            beforeBounds: _leftward ? _currentBounds : _targetBounds,
            afterBounds: _leftward ? _targetBounds : _currentBounds,
          )
        : PageFlipPainter(
            type: widget.flipType,
            front: before,
            under: after,
            progress: progress,
            tilt: _tilt,
            middleY: _middleY,
            scheme: scheme,
            frame: frame,
            paper: paper,
            backPaper: _backPaper,
            imageBounds: _pageBounds,
          );
    return CustomPaint(painter: painter);
  }
}
