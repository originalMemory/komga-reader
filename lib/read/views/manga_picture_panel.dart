import 'package:flutter/foundation.dart' show mapEquals;
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/models/manga_picture.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';

class MangaPicturePanel extends StatelessWidget {
  static final _labels = {for (final name in MangaPicture.presets.keys) name: name};
  final ValueNotifier<MangaPicture> picture;
  final bool temporary;
  const MangaPicturePanel({super.key, required this.picture, required this.temporary});

  static Future<void> show(BuildContext context, ValueNotifier<MangaPicture> picture, String? seriesId) async {
    final before = picture.value;
    await showDialog<void>(
      context: context,
      animationStyle: UiMotion.dialog(context),
      barrierColor: Colors.transparent,
      builder: (_) => MangaPicturePanel(picture: picture, temporary: seriesId == null),
    );
    if (seriesId != null && !mapEquals(before.values, picture.value.values)) await picture.value.save(seriesId);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height || size.width >= 760;
    final colors = Theme.of(context).colorScheme;
    final scope = temporary ? '本次阅读' : '本系列';
    return Dialog(
      alignment: wide ? Alignment.centerRight : Alignment.bottomCenter,
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(12),
      constraints: BoxConstraints(maxWidth: wide ? 354 : 440, maxHeight: size.height * (wide ? .92 : .60)),
      child: GlassSurface(
        radius: 24,
        tone: GlassTone.overlay,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: ValueListenableBuilder(
          valueListenable: picture,
          builder: (context, current, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.tonality_rounded, size: 21, color: colors.primary),
                  const SizedBox(width: 8),
                  Text('画面调整', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  Text(current.preset == '自定义' ? '$scope · 自定义' : '$scope生效', style: Theme.of(context).textTheme.bodySmall),
                  IconButton(
                    tooltip: '完成',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check_rounded),
                  ),
                ],
              ),
              Flexible(child: SingleChildScrollView(child: _controls(current))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls(MangaPicture current) => Column(
    children: [
      PanelOptions(
        labels: _labels,
        value: current.preset,
        onChanged: (name) => picture.value = MangaPicture(MangaPicture.presets[name]!),
      ),
      const SizedBox(height: 8),
      _slider('亮度', 'brightness', -50, 50),
      _slider('对比度', 'contrast', -80, 80),
      _slider('色温', 'warmth', -100, 100),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        title: const Text('高级调整', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        dense: true,
        children: [
          _slider('黑场', 'black', 0, 96),
          _slider('白场', 'white', 159, 255),
          _slider('饱和度', 'saturation', -100, 100, enabled: current['gray'] == 0),
          Row(children: [_toggle('去色', 'gray'), _toggle('反色', 'invert')]),
        ],
      ),
    ],
  );

  Widget _slider(String label, String key, int min, int max, {bool enabled = true}) {
    final value = picture.value[key];
    return SizedBox(
      height: 42,
      child: Row(
        children: [
          SizedBox(width: 48, child: Text(label)),
          Expanded(
            child: Slider(
              min: min.toDouble(),
              max: max.toDouble(),
              value: value.toDouble(),
              onChanged: enabled
                  ? (v) {
                      final next = v.round();
                      if (next != picture.value[key]) picture.value = picture.value.change(key, next);
                    }
                  : null,
            ),
          ),
          SizedBox(width: 36, child: Text(enabled ? '$value' : '—', textAlign: TextAlign.end)),
        ],
      ),
    );
  }

  Widget _toggle(String label, String key) => Expanded(
    child: Row(
      children: [
        Text(label),
        const SizedBox(width: 10),
        Switch(
          value: picture.value[key] == 1,
          onChanged: (value) => picture.value = picture.value.change(key, value ? 1 : 0),
        ),
      ],
    ),
  );
}
