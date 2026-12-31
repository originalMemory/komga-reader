import 'dart:async';

import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/helper/mobile_reading.dart';
import 'package:material_ui/material_ui.dart';

class ReadingScreenPanel extends StatefulWidget {
  final Alignment alignment;
  final bool? rtl;
  const ReadingScreenPanel._(this.alignment, this.rtl);

  static void show(BuildContext context, {required bool? rtl}) {
    final alignment = ReaderPanel.quickAlignment;
    ReaderPanel.show<void>(context, alignment: alignment, builder: (_) => ReadingScreenPanel._(alignment, rtl));
  }

  @override
  State<ReadingScreenPanel> createState() => _ReadingScreenPanelState();
}

class _ReadingScreenPanelState extends State<ReadingScreenPanel> {
  final screen = MobileReading.instance;
  final prefs = GlobalConstant.instance;
  late final AppLifecycleListener _lifecycle;
  double? _level;
  bool _custom = false;
  int _minutes = 20;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () {
      if (screen.brightness == null) _readBrightness();
    });
    _readBrightness();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _readBrightness() async {
    final level = await screen.currentBrightness();
    if (mounted) setState(() => _level = screen.brightness ?? level);
  }

  void _setTimer(int? minutes) {
    screen.setTimer(minutes);
    setState(() => _custom = false);
  }

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).textTheme.bodySmall;
    final forward = prefs.tapLayout == TapLayout.forward;
    final leftNext = widget.rtl != (prefs.tapLayout == TapLayout.reversed);
    return ReaderPanel(
      title: '屏幕与计时',
      icon: Icons.brightness_6_outlined,
      alignment: widget.alignment,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            PanelGroup(
              '屏幕亮度',
              trailing: TextButton(
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: screen.brightness == null
                    ? null
                    : () {
                        setState(() => screen.brightness = null);
                        screen.applyScreen();
                        _readBrightness();
                      },
                child: Text(screen.brightness == null ? '跟随系统' : '恢复系统'),
              ),
              children: [
                Row(
                  children: [
                    const Icon(Icons.brightness_low_rounded, size: 20),
                    Expanded(
                      child: Slider(
                        min: .01,
                        value: _level ?? .01,
                        onChanged: _level == null
                            ? null
                            : (value) {
                                setState(() => _level = screen.brightness = value);
                                screen.applyScreen();
                              },
                      ),
                    ),
                    Text(_level == null ? '—' : '${(_level! * 100).round()}%'),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('阅读时保持常亮'),
                  subtitle: const Text('离开阅读或切到后台时恢复屏幕设置'),
                  value: prefs.keepScreenOn,
                  onChanged: (value) {
                    setState(() => prefs.keepScreenOn = value);
                    screen.applyScreen();
                  },
                ),
              ],
            ),
            if (widget.rtl != null) PanelGroup(
              '单手翻页',
              children: [
                PanelOptions(
                  labels: const {TapLayout.normal: '跟随方向', TapLayout.reversed: '左右互换', TapLayout.forward: '两侧前进'},
                  value: prefs.tapLayout,
                  onChanged: (value) => setState(() => prefs.tapLayout = value),
                ),
                const SizedBox(height: 10),
                Text(
                  forward
                      ? '轻点两侧均前进，反向滑动可回上一页'
                      : leftNext
                      ? '点左侧前进，点右侧后退'
                      : '点右侧前进，点左侧后退',
                  style: hint,
                ),
              ],
            ),
            PanelGroup(
              '睡前计时',
              children: [
                Text('到时退出阅读，切到后台仍计时', style: hint),
                const SizedBox(height: 6),
                if (screen.deadline case final end?)
                  Row(
                    children: [
                      Expanded(child: ReadingCountdown(end, prefix: '剩余 ')),
                      TextButton(onPressed: () => _setTimer(null), child: const Text('取消计时')),
                    ],
                  )
                else if (_custom)
                  Row(
                    children: [
                      IconButton(
                        tooltip: '返回预设',
                        onPressed: () => setState(() => _custom = false),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text('$_minutes 分钟'),
                      Expanded(
                        child: Slider(
                          min: 1,
                          max: 120,
                          divisions: 119,
                          value: _minutes.toDouble(),
                          onChanged: (value) => setState(() => _minutes = value.round()),
                        ),
                      ),
                      FilledButton(onPressed: () => _setTimer(_minutes), child: const Text('开始')),
                    ],
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      for (final minutes in [15, 30, 60])
                        TextButton(onPressed: () => _setTimer(minutes), child: Text('$minutes 分钟')),
                      TextButton(onPressed: () => setState(() => _custom = true), child: const Text('自定义')),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ReadingCountdown extends StatelessWidget {
  final DateTime end;
  final String prefix;
  const ReadingCountdown(this.end, {super.key, this.prefix = ''});

  @override
  Widget build(BuildContext context) => StreamBuilder<void>(
    stream: Stream<void>.periodic(const Duration(seconds: 1)),
    builder: (_, _) {
      final remaining = end.difference(DateTime.now());
      final seconds = remaining.isNegative ? 0 : (remaining.inMilliseconds / 1000).ceil();
      final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
      final rest = (seconds % 60).toString().padLeft(2, '0');
      return Text('$prefix$minutes:$rest', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]));
    },
  );
}
