part of 'epub_bg_view.dart';

class PaperMotionSwitch extends StatelessWidget {
  const PaperMotionSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = GlobalConstant.instance;
    return ValueListenableBuilder(
      valueListenable: prefs.commonBox.listenable(keys: [GlobalConstant.paperMotionKey]),
      builder: (_, _, _) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('阅读背景动效'),
        subtitle: const Text('EPUB 内置插画与漫画共用，系统开启减少动态效果时暂停'),
        value: prefs.paperMotion,
        onChanged: (enabled) => prefs.paperMotion = enabled,
      ),
    );
  }
}

typedef _PaperStyle = ({BookTheme theme, bool dark, double opacity, bool manga});

// 只在当前纸面挂载动画层。静态插画与正文都不订阅时钟。
class _PaperMotion extends StatefulWidget {
  final _PaperStyle style;
  final bool? spread;
  final Widget child;
  final DecorationImage illustration;
  final int pageTurns;
  _PaperMotion({required this.style, required this.spread, required this.illustration, required this.child, this.pageTurns = 0})
    : super(key: ValueKey(illustration.image));

  @override
  State<_PaperMotion> createState() => _PaperMotionState();
}

class _PaperMotionState extends State<_PaperMotion> with WidgetsBindingObserver {
  final _phase = ValueNotifier(0.0);
  final _time = Stopwatch();
  late final _separate = ReaderWindow.open;
  Timer? _timer;
  bool _visible = false;
  static final _program = ui.FragmentProgram.fromAsset('shaders/paper.frag');
  ui.FragmentShader? _shader;
  ImageInfo? _art;
  bool _ready = false;
  Future<void>? _loading;
  double _gust = 0, _velocity = 0;

  @override
  void didUpdateWidget(_PaperMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.style.theme == BookTheme.lantern && widget.pageTurns != oldWidget.pageTurns && _visible) {
      _velocity = math.min(.46, _velocity + .31);
    }
  }

  Future<void> _loadShader() async {
    try {
      final program = await _program;
      if (!mounted) return;
      // 与底图共用 ImageCache 中的解码结果，取景变化只更新采样坐标。
      final stream = widget.illustration.image.resolve(createLocalImageConfiguration(context));
      final first = Completer<ImageInfo>();
      final listener = ImageStreamListener((info, _) => first.complete(info), onError: first.completeError);
      stream.addListener(listener);
      final info = await first.future.whenComplete(() => stream.removeListener(listener));
      if (!mounted) {
        info.dispose();
        return;
      }
      _art = info;
      final shader = program.fragmentShader();
      _shader = shader;
      shader.setImageSampler(0, info.image);
    } catch (error) {
      _shader?.dispose();
      _shader = null;
      _art?.dispose();
      _art = null;
      if (kDebugMode) debugPrint('阅读动效沿用 Canvas: $error');
    }
    if (mounted) {
      setState(() => _ready = true);
      _sync();
    }
  }

  @override
  void initState() {
    super.initState();
    if (_separate) {
      ReaderWindow.focused.addListener(_sync);
    } else {
      WidgetsBinding.instance.addObserver(this);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled && (ModalRoute.isCurrentOf(context) ?? true);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _sync();

  void _sync() {
    // Windows 首次显示时可能尚未收到应用生命周期事件。
    final state = WidgetsBinding.instance.lifecycleState;
    final active = _separate
        ? ReaderWindow.focused.value
        : state == AppLifecycleState.resumed || (Platform.isWindows && state == null);
    if (!_visible || !active) {
      _timer?.cancel();
      _timer = null;
      _time.stop();
      return;
    }
    // 隐藏的预排纸面不申请纹理。首次加载时保持静态，避免潮汐先闪现旧画笔。
    if (!_ready) {
      _loading ??= _loadShader();
      return;
    }
    // 首次等待阅读页入场，翻页不打断循环。
    _timer ??= Timer(_time.elapsed == Duration.zero ? const Duration(milliseconds: 650) : Duration.zero, () {
      _time.start();
      _timer = Timer.periodic(const Duration(milliseconds: 42), (_) {
        // 翻页只给一次推力，借用纸面的时钟衰减，不重启萤火和白狐的循环。
        if (_gust != 0 || _velocity != 0) {
          _velocity = (_velocity - .085 * _gust) * .83;
          _gust += _velocity;
          if (_gust.abs() + _velocity.abs() < .003) _gust = _velocity = 0;
          _shader?.setFloat(24, _gust);
        }
        final period = widget.style.theme == BookTheme.lantern ? 108000 : 6000;
        _phase.value = (_time.elapsedMilliseconds % period) / period;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_separate) {
      ReaderWindow.focused.removeListener(_sync);
    } else {
      WidgetsBinding.instance.removeObserver(this);
    }
    _shader?.dispose();
    _art?.dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      RepaintBoundary(child: widget.child),
      if (_ready)
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PaperPainter(widget.style, _phase, widget.spread, widget.illustration, _shader, _art?.image),
              ),
            ),
          ),
        ),
    ],
  );
}
