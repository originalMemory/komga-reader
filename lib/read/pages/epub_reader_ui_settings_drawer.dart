import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/read/helper/reader_end.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/read/utils/book_layout.dart';
import 'package:komga_reader/read/utils/reader_fonts.dart';
import 'package:komga_reader/read/views/reader_font_panel.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/common/ui/reader_mode_selector.dart';
import 'package:komga_reader/read/models/novel_read_config.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart';
import 'package:komga_reader/read/views/flip/enums.dart';

class EpubReaderUiSettingsDrawer extends StatefulWidget {
  final ReaderEnd? end;
  final bool web;
  final bool appearance;
  const EpubReaderUiSettingsDrawer({super.key, required this.end, this.web = false, this.appearance = false});

  static Future<void> show(BuildContext context, {required ReaderEnd? end, bool web = false, bool appearance = false}) {
    return ReaderPanel.show<void>(
      context,
      alignment: Alignment.centerRight,
      builder: (_) => EpubReaderUiSettingsDrawer(end: end, web: web, appearance: appearance),
    );
  }

  @override
  State<EpubReaderUiSettingsDrawer> createState() => _EpubReaderUiSettingsDrawerState();
}

class _EpubReaderUiSettingsDrawerState extends State<EpubReaderUiSettingsDrawer> {
  final prefs = GlobalConstant.instance;
  (String, double)? _preview;
  bool _picking = false;
  void _updateSettings(EpubReaderUiSettings value) => setState(() => prefs.epubReaderUiSettings = value);
  void _updateStyle(EpubWebStyle value) => setState(() => prefs.setEpubPageStyle(value, web: widget.web));

  static const _padding = EdgeInsets.fromLTRB(16, 0, 16, 8);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    final style = prefs.epubPageStyle(web: widget.web);
    final layout = BookLayout.forScreen(MediaQuery.sizeOf(context), style);
    return ReaderPanel(
      reading: true,
      alignment: Alignment.centerRight,
      title: '阅读设置',
      icon: Icons.settings_rounded,
      child: DefaultTabController(
        length: 3,
        initialIndex: widget.appearance ? 1 : 0,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: TabBar(
                indicator: BoxDecoration(color: colors.primaryContainer, borderRadius: radius),
                splashBorderRadius: radius,
                indicatorSize: TabBarIndicatorSize.tab,
                labelPadding: EdgeInsets.zero,
                labelColor: colors.onPrimaryContainer,
                tabs: const [
                  Tab(height: 42, text: '排版'),
                  Tab(height: 42, text: '外观'),
                  Tab(height: 42, text: '行为'),
                ],
              ),
            ),
            Expanded(child: TabBarView(children: [_typography(style, layout), _appearance(layout), _behavior(layout)])),
          ],
        ),
      ),
    );
  }

  Widget _typography(EpubWebStyle style, BookLayout? layout) {
    final settings = prefs.epubReaderUiSettings;
    return ListView(
      padding: _padding,
      children: [
        PanelGroup(
          '文字排版',
          ornament: Ornament.appearance,
          children: widget.web
              ? [
                  _slider(
                    '字号',
                    style.fontSizeMultiplier,
                    .5,
                    3,
                    .1,
                    '×',
                    (v) => _updateStyle(style.copyWith(fontSizeMultiplier: v)),
                  ),
                  _slider(
                    '行高',
                    style.lineHeightMultiplier,
                    .5,
                    3,
                    .1,
                    '×',
                    (v) => _updateStyle(style.copyWith(lineHeightMultiplier: v)),
                  ),
                  _slider(
                    '字重',
                    style.weightMultiplier,
                    .5,
                    2,
                    .1,
                    '×',
                    (v) => _updateStyle(style.copyWith(weightMultiplier: v)),
                  ),
                  _slider(
                    '字距',
                    style.letterSpacingAdder,
                    -5,
                    10,
                    .5,
                    'px',
                    (v) => _updateStyle(style.copyWith(letterSpacingAdder: v)),
                  ),
                  _slider(
                    '词距',
                    style.wordSpacingAdder,
                    -5,
                    10,
                    .5,
                    'px',
                    (v) => _updateStyle(style.copyWith(wordSpacingAdder: v)),
                  ),
                  const SizedBox(height: 6),
                  PanelOptions(
                    value: style.align,
                    labels: const {'left': '左对齐', 'center': '居中', 'right': '右对齐', 'justify': '两端'},
                    onChanged: (v) => _updateStyle(style.copyWith(align: v)),
                  ),
                ]
              : [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('正文字体'),
                    subtitle: Text(ReaderFonts.label(ReaderFonts.selected), maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await ReaderPanel.show<void>(
                        context,
                        alignment: Alignment.centerRight,
                        builder: (_) => const ReaderFontPanel(),
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                  _slider(
                    '字号',
                    settings.fontSize,
                    10,
                    24,
                    1,
                    'px',
                    (v) => _updateSettings(settings.copyWith(fontSize: v)),
                  ),
                  _slider(
                    '字距',
                    settings.letterSpacing,
                    -2,
                    5,
                    .1,
                    'px',
                    (v) => _updateSettings(settings.copyWith(letterSpacing: v)),
                  ),
                  _slider(
                    '行距',
                    settings.lineSpacing,
                    1,
                    2.5,
                    .1,
                    '×',
                    (v) => _updateSettings(settings.copyWith(lineSpacing: v)),
                  ),
                  _slider(
                    '段距',
                    settings.paragraphSpacing,
                    0,
                    2,
                    .1,
                    'em',
                    (v) => _updateSettings(settings.copyWith(paragraphSpacing: v)),
                  ),
                ],
        ),
        PanelGroup(
          '页面边距',
          ornament: Ornament.layout,
          children: widget.web || layout != null
              ? [
                  _slider('上方', style.marginTop, 0, 50, 1, '', (v) => _updateStyle(style.copyWith(marginTop: v))),
                  _slider('下方', style.marginBottom, 0, 50, 1, '', (v) => _updateStyle(style.copyWith(marginBottom: v))),
                  _slider('左右', style.marginSide, 0, 50, 1, '', (v) => _updateStyle(style.copyWith(marginSide: v))),
                  if (layout != null)
                    _slider(
                      '栏间距',
                      style.columnGapPercent,
                      50,
                      150,
                      1,
                      '%',
                      (v) => _updateStyle(style.copyWith(columnGapPercent: v)),
                    ),
                ]
              : [
                  _slider(
                    '上方',
                    settings.paddingTop,
                    0,
                    50,
                    1,
                    '',
                    (v) => _updateSettings(settings.copyWith(paddingTop: v)),
                  ),
                  _slider(
                    '下方',
                    settings.paddingBottom,
                    0,
                    50,
                    1,
                    '',
                    (v) => _updateSettings(settings.copyWith(paddingBottom: v)),
                  ),
                  _slider(
                    '左侧',
                    settings.paddingLeft,
                    0,
                    50,
                    1,
                    '',
                    (v) => _updateSettings(settings.copyWith(paddingLeft: v)),
                  ),
                  _slider(
                    '右侧',
                    settings.paddingRight,
                    0,
                    50,
                    1,
                    '',
                    (v) => _updateSettings(settings.copyWith(paddingRight: v)),
                  ),
                ],
        ),
      ],
    );
  }

  void _savePaper(String key, Object value) {
    setState(() {
      prefs.commonBox.put(key, value);
    });
  }

  Widget _followTheme(String key) {
    final following = prefs.themeChoice(key).isEmpty;
    return Semantics(
      selected: following,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          backgroundColor: following ? Theme.of(context).colorScheme.primaryContainer : null,
          visualDensity: VisualDensity.compact,
        ),
        onPressed: () => _savePaper(key, ''),
        icon: Icon(following ? Icons.check_rounded : Icons.link_rounded, size: 16),
        label: const Text('跟随主题'),
      ),
    );
  }

  Widget _themeOptions(String key, {bool frame = false}) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final choice = prefs.themeChoice(key);
    final font = MediaQuery.textScalerOf(context).scale(13);
    Widget tile(BookTheme style) {
      final selected = choice == style.name;
      final ink = style.ink(dark);
      final label = frame ? style.frameLabel : style.label;
      return Semantics(
        selected: selected,
        button: true,
        child: Material(
          clipBehavior: Clip.antiAlias,
          color: Color.lerp(style.paper(dark), ink, selected ? .15 : .045),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: selected ? ink : ink.withValues(alpha: .21), width: selected ? 1.5 : 1),
          ),
          child: InkWell(
            onTap: () => _savePaper(key, style.name),
            child: SizedBox(
              height: 33 + font * 1.5,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (frame)
                    Positioned.fill(child: CustomPaint(painter: _FrameCorners(style, dark)))
                  else
                    Positioned(
                      bottom: 3,
                      child: ExcludeSemantics(child: style.ornament('chapter', dark, width: 62, height: 16)),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(8, 0, 8, frame ? 6 : 13),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ink),
                      ),
                    ),
                  ),
                  if (selected) Positioned(right: 4, top: 3, child: Icon(Icons.check_rounded, size: 14, color: ink)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, bounds) {
        // 书框和插画共用列宽，末行保留空位。
        const gap = 8.0;
        final columns = ((bounds.maxWidth + gap) / (font * 4 + 24 + gap)).floor().clamp(1, 3);
        final width = (bounds.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final style in BookTheme.values) SizedBox(width: width, child: tile(style))],
        );
      },
    );
  }

  Widget _appearance(BookLayout? layout) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final key = prefs.paperSourceKey(dark);
    final themeKey = prefs.paperKey(dark);
    final paper = prefs.epubPaper(dark);
    return ListView(
      padding: _padding,
      children: [
        if (layout != null)
          PanelGroup('书框', trailing: _followTheme(GlobalConstant.frameThemeKey), children: [
            _themeOptions(GlobalConstant.frameThemeKey, frame: true),
          ]),
        PanelGroup(
          '阅读背景',
          ornament: Ornament.detail,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('日夜共用背景'),
              subtitle: Text(paper.shared ? '共用类型和图片，浓度分别记忆' : '当前设置${dark ? '夜间' : '日间'}背景'),
              value: paper.shared,
              onChanged: _picking
                  ? null
                  : (enabled) async {
                      await prefs.setSharePaper(enabled, dark: dark);
                      if (mounted) setState(() {});
                    },
            ),
            const SizedBox(height: 8),
            PanelOptions(
              value: paper.mode,
              labels: const {EpubBackground.builtIn: '内置', EpubBackground.solid: '纯色', EpubBackground.image: '自定义图片'},
              onChanged: (mode) {
                if (_picking) return;
                if (mode == EpubBackground.image && paper.image == null) {
                  _pickImage(key);
                } else {
                  _savePaper('${key}Mode', mode.name);
                }
              },
            ),
            const SizedBox(height: 12),
            if (paper.mode == EpubBackground.solid)
              _colorPicker(key, dark, paper)
            else ...[
              if (paper.mode == EpubBackground.builtIn) ...[
                Row(children: [
                  const Expanded(child: Text('内置插画')),
                  _followTheme('${key}Theme'),
                ]),
                const SizedBox(height: 6),
                _themeOptions('${key}Theme'),
                if (paper.theme != BookTheme.plain) const PaperMotionSwitch(),
              ],
              if (paper.mode == EpubBackground.image) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _picking ? null : () => _pickImage(key),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('更换图片'),
                      ),
                    ),
                    IconButton(
                      tooltip: paper.shared ? '移除共用背景' : '移除当前背景',
                      onPressed: _picking ? null : () => _removeImage(key),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                PanelOptions(
                  value: paper.contain,
                  labels: const {false: '铺满页面', true: '完整显示'},
                  onChanged: (v) => _savePaper('${key}Contain', v),
                ),
              ],
              if (paper.mode == EpubBackground.image || paper.theme != BookTheme.plain)
                _slider(dark ? '夜间浓度' : '日间浓度', (paper.opacity * 100).roundToDouble(), 0, 100, 1, '%', (value) {
                  _savePaper(paper.mode == EpubBackground.image ? '${themeKey}ImageOpacity' : themeKey, value / 100);
                }),
              if (paper.mode == EpubBackground.image)
                Text('图片仅保存在本机，不随阅读备份导出。', style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ],
    );
  }

  Widget _colorPicker(String key, bool dark, EpubPaper paper) {
    final selected = paper.color;
    final nightPalette = dark && !paper.shared;
    final palette = nightPalette
        ? const [0x14232e, 0x101010, 0x232529, 0x1b3029, 0x30261f, 0x292338]
        : const [0xf5f1e5, 0xffffff, 0xe6eaeb, 0xdcefe2, 0xc9e0eb, 0xf4e3de];
    String hex(int rgb) => rgb.toRadixString(16).padLeft(6, '0').toUpperCase();
    void apply(int rgb) => _savePaper('${key}Color', rgb);
    final color = Color(0xff000000 | selected);
    final nightColor = EpubBgView.paperColor(true, paper);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final rgb in palette)
              Flexible(
                child: Semantics(
                  selected: rgb == selected,
                  child: IconButton(
                    tooltip: '#${hex(rgb)}',
                    style: IconButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: Color(0xff000000 | rgb),
                      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                    ),
                    onPressed: () => apply(rgb),
                    icon: Icon(
                      rgb == selected ? Icons.check_rounded : null,
                      color: nightPalette ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: ValueKey((key, selected)),
          autocorrect: false,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) => v == null || v.isEmpty || v.length == 6 ? null : '请输入六位十六进制色值',
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(
            labelText: paper.shared ? '日间色值' : '自定义色值',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: hex(selected),
            prefixText: '#',
            suffixIcon: Icon(Icons.circle, color: color),
            helperText:
                ThemeData.estimateBrightnessForColor(color) == (nightPalette ? Brightness.dark : Brightness.light)
                ? null
                : '当前底色可能影响文字辨认',
          ),
          onChanged: (text) {
            if (text.length == 6) apply(int.parse(text, radix: 16));
          },
        ),
        if (paper.shared)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.dark_mode_outlined, color: Theme.of(context).colorScheme.primary),
            title: const Text('夜间自动配色'),
            subtitle: Text('#${hex(nightColor.toARGB32() & 0xffffff)}'),
            trailing: DecoratedBox(
              decoration: BoxDecoration(
                color: nightColor,
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).colorScheme.outline),
              ),
              child: const SizedBox.square(dimension: 30),
            ),
          ),
      ],
    );
  }

  Future<void> _pickImage(String key) async {
    setState(() => _picking = true);
    int? pending;
    try {
      final picked = await FilePicker.pickFile(dialogTitle: '选择阅读背景', type: FileType.image);
      if (picked == null || !mounted) return;
      final id = DateTime.now().microsecondsSinceEpoch;
      pending = id;
      await picked.readAsByteStream().cast<List<int>>().pipe(EpubBgView.imageFile(id).openWrite());
      if (!mounted) return;
      // 先用阅读页相同的解码尺寸验证新图，失败时保留旧图。
      Object? error;
      await precacheImage(EpubBgView.customImage(id), context, onError: (e, _) => error = e);
      if (error != null) throw error!;
      if (!mounted) return;
      final previous = prefs.commonBox.get('${key}Image') as int?;
      await prefs.commonBox.putAll({'${key}Image': id, '${key}Mode': EpubBackground.image.name});
      pending = null;
      if (previous != null) await _deleteCopy(previous);
    } catch (_) {
      if (mounted) ReaderWindow.notice('无法读取这张图片，请换一张重试', type: NotifyType.error, context: context);
    } finally {
      if (pending != null) await _deleteCopy(pending);
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _removeImage(String key) async {
    final id = prefs.commonBox.get('${key}Image') as int?;
    await prefs.commonBox.putAll({'${key}Image': null, '${key}Mode': EpubBackground.builtIn.name});
    if (mounted) setState(() {});
    if (id != null) await _deleteCopy(id);
  }

  Future<void> _deleteCopy(int id) async {
    if (prefs.usesPaperImage(id)) return;
    try {
      await EpubBgView.customImage(id).evict();
      await EpubBgView.imageFile(id).delete();
    } on FileSystemException catch (_) {
      // 旧副本清理失败不影响新背景。
    }
  }

  Widget _behavior(BookLayout? layout) => ListView(
    padding: _padding,
    children: [
      ?readerWindowSettings(),
      if (widget.end case final end?)
        PanelGroup(
          '本书模式 · 下次打开生效',
          ornament: Ornament.layout,
          children: [ReaderModeSelector(epubId: end.book.id)],
        ),
      if (!isDesktop || layout?.spread == true)
        PanelGroup(
          '翻页方式',
          ornament: Ornament.turn,
          children: [
            PanelOptions(
              value: prefs.flipType,
              labels: FlipAnimType.labels,
              onChanged: (v) => setState(() => prefs.setFlipType(v)),
            ),
          ],
        ),
      ?widget.end?.settings(),
    ],
  );

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    double step,
    String unit,
    ValueChanged<double> onChanged,
  ) {
    final colors = Theme.of(context).colorScheme;
    if (_preview case (final name, final preview) when name == label) value = preview;
    final divisions = ((max - min) / step).round();
    void change(double v) => onChanged(((v / step).round() * step).clamp(min, max));
    final title = Text(label, style: const TextStyle(fontSize: 14));
    final amount = Text(
      '${value.toStringAsFixed(step == 1 ? 0 : 1)}$unit',
      textAlign: TextAlign.end,
      style: TextStyle(color: colors.primary, fontSize: 13, fontWeight: FontWeight.w600),
    );
    final controls = <Widget>[
      IconButton(
        tooltip: '减小$label',
        icon: const Icon(Icons.remove_rounded, size: 18),
        onPressed: value > min ? () => change(value - step) : null,
      ),
      Expanded(
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTickMarkColor: Colors.transparent,
            inactiveTickMarkColor: Colors.transparent,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: (v) => setState(() => _preview = (label, v)),
            onChangeEnd: (v) {
              _preview = null;
              change(v);
            },
          ),
        ),
      ),
      IconButton(
        tooltip: '增大$label',
        icon: const Icon(Icons.add_rounded, size: 18),
        onPressed: value < max ? () => change(value + step) : null,
      ),
    ];
    final font = MediaQuery.textScalerOf(context).scale(14);
    return LayoutBuilder(
      builder: (context, bounds) {
        // 给两侧按钮和可拖动的滑轨留出空间。
        if (bounds.maxWidth < (label.length + 3) * font + 156) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: title),
                  amount,
                ],
              ),
              Row(children: controls),
            ],
          );
        }
        return Row(
          children: [
            title,
            ...controls,
            ConstrainedBox(constraints: const BoxConstraints(minWidth: 51), child: amount),
          ],
        );
      },
    );
  }
}

class _FrameCorners extends CustomPainter {
  final BookTheme style;
  final bool dark;
  const _FrameCorners(this.style, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    for (final right in [false, true]) {
      canvas.save();
      canvas.translate(right ? size.width : 0, size.height);
      canvas.scale(right ? -.25 : .25, -.25);
      style.paintCorner(canvas, dark);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FrameCorners old) => old.style != style || old.dark != dark;
}
