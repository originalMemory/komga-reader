import 'dart:math' show min, max;

import 'package:collection/collection.dart' show lowerBound;
import 'package:flutter/gestures.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:material_ui/material_ui.dart';

class MangaStrip extends StatefulWidget {
  final MangaReaderCubit reader;
  final Size viewport;
  final double width;
  final Widget Function(int index, Size slot, ValueChanged<Size> onSize) image;
  final VoidCallback showMenu;
  final VoidCallback onEnd;

  const MangaStrip({
    super.key,
    required this.reader,
    required this.viewport,
    required this.width,
    required this.image,
    required this.showMenu,
    required this.onEnd,
  });

  @override
  State<MangaStrip> createState() => MangaStripState();
}

class MangaStripState extends State<MangaStrip> {
  late final _pages = widget.reader.state.pages;
  late final _ratios = [for (final page in _pages.info) page.width > 0 && page.height > 0 ? page.height / page.width : null];
  late final _tops = List.filled(_pages.length + 1, 0.0);
  late final ScrollController _controller;
  double get _bottom => max(0, _tops.last - widget.viewport.height);
  late ({int first, int last}) _visible;
  bool _layoutPending = true;
  bool _jumping = false;
  bool get _canFinish => !_layoutPending && _ratios.last != null;
  double? _pull;
  DateTime? _lastWheel;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController(keepScrollOffset: false)..addListener(_scrolled);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MangaStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewport != oldWidget.viewport || widget.width != oldWidget.width) _layoutPending = true;
  }

  double get _target {
    final page = widget.reader.state.page;
    return min(_bottom, _tops[page] + widget.reader.scrollFraction * (_tops[page + 1] - _tops[page]));
  }

  // 同一帧解码完成的图片一起排版。只在布局阶段修正偏移，保留手指拖动和惯性。
  void _measure(int index, Size size) {
    final ratio = size.height / size.width;
    if (_ratios[index] == ratio) return;
    _ratios[index] = ratio;
    if (_layoutPending) return;
    _layoutPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  Widget _content(BuildContext context, BoxConstraints constraints) {
    if (_layoutPending) {
      _layoutPending = false;
      for (var i = 0; i < _pages.length; i++) {
        _tops[i + 1] = _tops[i] + widget.width * (_ratios[i] ?? 1.414);
      }
      final target = _target;
      _visible = _range(target);
      if (_controller.offset != target) _controller.position.correctBy(target - _controller.offset);
    }
    return SizedBox(
      width: widget.viewport.width,
      height: _tops.last,
      child: Stack(
        children: [
          for (var i = _visible.first; i <= _visible.last; i++)
            Positioned(
              key: ValueKey(i),
              top: _tops[i],
              left: (widget.viewport.width - widget.width) / 2,
              child: widget.image(i, Size(widget.width, _tops[i + 1] - _tops[i]), (size) => _measure(i, size)),
            ),
        ],
      ),
    );
  }

  void jumpToPage(int index) {
    // 最后几页可能同时装进一屏，导航保留选中页，不能因滚动距离被截短而误判读完。
    widget.reader.switchToPage(index);
    final target = _target;
    setState(() => _visible = _range(target));
    _jumping = true;
    _controller.jumpTo(target);
    _jumping = false;
  }

  void step(bool forward) {
    final offset = _controller.offset;
    if (forward && offset >= _bottom) {
      _finish();
      return;
    }
    final step = widget.viewport.height * .9;
    final target = (offset + (forward ? step : -step)).clamp(0.0, _bottom);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpTo(target);
    } else {
      _controller.animateTo(target, duration: UiMotion.standard, curve: Curves.easeOut);
    }
  }

  int _pageAt(double y) {
    final i = lowerBound(_tops, y);
    if (i < _pages.length && _tops[i] == y) return i;
    return (i - 1).clamp(0, _pages.length - 1);
  }

  // 上下各预载半屏，只有图片进出范围时才更新组件。
  ({int first, int last}) _range(double y) =>
      (first: _pageAt(y - widget.viewport.height * .5), last: _pageAt(y + widget.viewport.height * 1.5));

  void _scrolled() {
    if (_jumping) return;
    final y = _controller.offset.clamp(0.0, _bottom);
    final range = _range(y);
    if (range != _visible) setState(() => _visible = range);
    if (y >= _bottom && _canFinish) {
      widget.reader.switchToPage(_pages.length - 1, fraction: 1);
    } else {
      final page = _pageAt(y);
      widget.reader.switchToPage(page, fraction: (y - _tops[page]) / (_tops[page + 1] - _tops[page]));
    }
  }

  void _finish() {
    if (!_canFinish) return;
    widget.reader.switchToPage(_pages.length - 1, fraction: 1);
    widget.onEnd();
  }

  // 只有从底部再次起手才能触发下一本，惯性滚动到末尾时停住。
  bool _notice(ScrollNotification event) {
    if (event is ScrollStartNotification) {
      _pull = event.dragDetails != null && event.metrics.extentAfter == 0 ? 0 : null;
    } else if (event is OverscrollNotification && event.dragDetails != null && _pull != null) {
      _pull = _pull! + event.overscroll;
    } else if (event is ScrollEndNotification) {
      if ((_pull ?? 0) > 60 && event.metrics.extentAfter == 0) _finish();
      _pull = null;
    }
    return false;
  }

  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final now = DateTime.now();
    final previous = _lastWheel;
    _lastWheel = now;
    if (_controller.offset >= _bottom &&
        event.scrollDelta.dy > 0 &&
        (previous == null || now.difference(previous).inMilliseconds > 350)) {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    return Listener(
      onPointerSignal: _wheel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.showMenu,
        child: NotificationListener<ScrollNotification>(
          onNotification: _notice,
          child: ScrollConfiguration(
            behavior: behavior.copyWith(dragDevices: {...behavior.dragDevices, PointerDeviceKind.mouse}),
            child: SingleChildScrollView(
              controller: _controller,
              physics: const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              child: LayoutBuilder(builder: _content),
            ),
          ),
        ),
      ),
    );
  }
}
