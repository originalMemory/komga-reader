import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/read/helper/mobile_reading.dart';
import 'package:komga_reader/read/views/reading_screen_panel.dart';
import 'package:komga_reader/common/model/reading_days.dart';
import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/router/app_router.dart';
import 'package:komga_reader/common/ui/title_bar.dart';

typedef ReaderAction = (IconData, String, VoidCallback);

class ReaderMenu extends StatefulWidget {
  final String bookTitle;
  final int index;
  final int count;
  final ValueChanged<int> onChanged;
  final String Function(int) titleAt;
  bool get chapters => onStep != null;
  final ReaderAction? bookmark;
  final ValueChanged<int>? onStep;
  final VoidCallback? onHistoryBack;
  final VoidCallback? onHistoryForward;
  final List<ReaderAction> tools;
  final VoidCallback onClose;
  final bool showThemeToggle;
  final bool continuous;
  final bool reverseProgress;
  final ({Future<double?> speed, int Function(int) remaining})? estimate;

  const ReaderMenu({
    super.key,
    required this.bookTitle,
    required this.index,
    required this.count,
    required this.onChanged,
    required this.titleAt,
    required this.bookmark,
    this.onStep,
    this.onHistoryBack,
    this.onHistoryForward,
    required this.tools,
    required this.onClose,
    this.showThemeToggle = true,
    this.continuous = false,
    this.reverseProgress = false,
    this.estimate,
  });

  @override
  State<ReaderMenu> createState() => _ReaderMenuState();
}

class _ReaderMenuState extends State<ReaderMenu> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: UiMotion.enter, reverseDuration: UiMotion.quick);
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_closing) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  late final _motion = _controller.drive(CurveTween(curve: Curves.easeOutCubic));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close([VoidCallback? action]) {
    if (_closing) return;
    setState(() => _closing = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onClose();
    } else {
      _controller.reverse().then((_) {
        if (mounted) widget.onClose();
      });
    }
    action?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    return Positioned.fill(
      child: AbsorbPointer(
        absorbing: _closing,
        child: FadeTransition(
          opacity: _motion,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(onTap: _close, child: ColoredBox(color: Colors.black.withValues(alpha: dark ? .38 : .22))),
              SafeArea(
                minimum: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SlideTransition(
                      position: _motion.drive(Tween(begin: const Offset(0, -.4), end: Offset.zero)),
                      child: _topBar(colors),
                    ),
                    Flexible(
                      child: SlideTransition(
                        position: _motion.drive(Tween(begin: const Offset(0, .18), end: Offset.zero)),
                        child: _bottomBar(colors),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(ColorScheme colors) {
    final hasHistory = widget.onHistoryBack != null || widget.onHistoryForward != null;
    final back = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BarIcon.back(context),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            widget.bookTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: _panel(
              InkWell(
                onTap: () => AppRouter.leaveReader(context),
                child: Padding(padding: const EdgeInsets.fromLTRB(12, 12, 18, 12), child: back),
              ),
            ),
          ),
          if (hasHistory || widget.bookmark != null) ...[
            const SizedBox(width: 10),
            _panel(Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasHistory) ...[
                  IconButton(
                    tooltip: '后退',
                    onPressed: widget.onHistoryBack == null ? null : () => _close(widget.onHistoryBack!),
                    icon: const Icon(Icons.undo_rounded),
                  ),
                  IconButton(
                    tooltip: '前进',
                    onPressed: widget.onHistoryForward == null ? null : () => _close(widget.onHistoryForward!),
                    icon: const Icon(Icons.redo_rounded),
                  ),
                  if (widget.bookmark != null) const SizedBox(height: 20, child: VerticalDivider(width: 1)),
                ],
                if (widget.bookmark case (final icon, final label, final action))
                  IconButton(tooltip: label, onPressed: () => _close(action), icon: Icon(icon, color: colors.primary)),
              ],
            )),
          ],
        ],
      ),
    );
  }

  Widget _bottomBar(ColorScheme colors) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 760 && (isDesktop || size.width > size.height);
    final buttons = [
      for (final (icon, label, action) in widget.tools) _tool(icon, label, () => _close(action)),
    ];
    if (widget.showThemeToggle) {
      final theme = AdaptiveTheme.of(context);
      final (icon, label) = switch (theme.mode.next()) {
        AdaptiveThemeMode.light => (Icons.light_mode_outlined, '日间'),
        AdaptiveThemeMode.dark => (Icons.dark_mode_outlined, '夜间'),
        AdaptiveThemeMode.system => (Icons.brightness_auto_outlined, '系统'),
      };
      buttons.insert(
        buttons.length ~/ 2,
        _tool(icon, label, () => theme.toggleThemeMode()),
      );
    }
    final tools = Row(children: buttons);
    final progress = ReaderProgress(
      index: widget.index,
      count: widget.count,
      onChanged: widget.onChanged,
      builder: (index, slider) => _progress(colors, wide, index, slider),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: wide ? (widget.chapters ? 960 : 760) : (widget.chapters ? 510 : 410)),
      child: _panel(
        SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(12, wide ? 12 : 16, 12, 10),
          child: wide
              ? Row(children: [
                  Expanded(flex: 6, child: progress),
                  const SizedBox(height: 56, child: VerticalDivider(width: 28)),
                  Expanded(flex: buttons.length, child: tools),
                ])
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  progress,
                  const Divider(indent: 10, endIndent: 10),
                  const SizedBox(height: 6),
                  tools,
                ]),
        ),
        bottom: true,
      ),
    );
  }

  Widget _progress(ColorScheme colors, bool wide, int index, Widget slider) {
    final title = widget.titleAt(index);
    final deadline = isDesktop ? null : MobileReading.instance.deadline;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.chapters ? '章节' : '页码'}  ${index + 1} / ${widget.count}',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (widget.estimate case final estimate?)
                      FutureBuilder<double?>(
                        future: estimate.speed,
                        builder: (_, snapshot) {
                          final speed = snapshot.data;
                          if (speed == null) return const SizedBox.shrink();
                          final minutes = (estimate.remaining(index) / speed).ceil();
                          if (minutes == 0) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              '本书剩余约 ${readingDuration(minutes * 60)}',
                              style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
                            ),
                          );
                        },
                      ),
                    if (title.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        title,
                        maxLines: wide ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: wide ? 16 : 18, height: 1.3, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (!isDesktop)
                TextButton.icon(
                  onPressed: () => _close(() => ReadingScreenPanel.show(context, rtl: widget.continuous ? null : widget.reverseProgress)),
                  icon: Icon(deadline == null ? Icons.brightness_6_outlined : Icons.timer_outlined, size: 19),
                  label: deadline == null ? const Text('屏幕') : ReadingCountdown(deadline),
                )
              else if (BookTheme.of(context) == BookTheme.lantern)
                ThemeMark(widget.chapters ? Ornament.menu : Ornament.bookmark, size: const Size(58, 32))
              else
                const ThemeMark(Ornament.menu, size: Size(96, 32)),
            ],
          ),
        ),
        if (widget.onStep case final step?)
          Row(children: [
            IconButton(
              tooltip: '上一章',
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: widget.index > 0 ? () => step(widget.index - 1) : null,
            ),
            Expanded(child: slider),
            IconButton(
              tooltip: '下一章',
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: widget.index + 1 < widget.count ? () => step(widget.index + 1) : null,
            ),
          ])
        else
          Directionality(textDirection: widget.reverseProgress ? TextDirection.rtl : TextDirection.ltr, child: slider),
      ],
    );
  }

  Widget _panel(Widget child, {bool bottom = false}) => GlassSurface(
    tone: GlassTone.overlay,
    radius: 26,
    child: CustomPaint(
      painter: readerDecoration(context, bottom ? Alignment.bottomCenter : Alignment.topCenter),
      child: child,
    ),
  );

  Widget _tool(IconData icon, String label, VoidCallback onTap) {
    final primary = Theme.of(context).colorScheme.primary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 43,
                height: 38,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: .085),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: UiMotion.swap(context, icon, Icon(icon, color: primary, size: 23)),
              ),
              const SizedBox(height: 5),
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class ReaderProgress extends StatefulWidget {
  final int index;
  final int count;
  final ValueChanged<int> onChanged;
  final Widget Function(int index, Widget slider) builder;

  const ReaderProgress({
    super.key,
    required this.index,
    required this.count,
    required this.onChanged,
    required this.builder,
  });

  @override
  State<ReaderProgress> createState() => _ReaderProgressState();
}

class _ReaderProgressState extends State<ReaderProgress> {
  int? _preview;

  @override
  Widget build(BuildContext context) {
    final index = _preview ?? widget.index;
    final last = widget.count - 1;
    return widget.builder(
      index,
      Slider(
        value: index.toDouble(),
        max: last.toDouble(),
        divisions: last > 0 ? last : null,
        onChanged: (value) => setState(() => _preview = value.round()),
        onChangeEnd: (value) {
          setState(() => _preview = null);
          if (value.round() != widget.index) widget.onChanged(value.round());
        },
      ),
    );
  }
}
