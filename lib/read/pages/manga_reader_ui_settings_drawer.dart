import 'dart:math' show min;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:komga_reader/read/helper/reader_end.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart';
import 'package:komga_reader/read/views/flip/enums.dart';
import 'package:material_ui/material_ui.dart';

abstract final class MangaReaderUiSettingsDrawer {
  static void show(
    BuildContext context, {
    required ReaderEnd? end,
    required MangaReaderCubit reader,
    required ValueChanged<PageMode> onPageModeChanged,
  }) {
    ReaderPanel.show(
      context,
      alignment: Alignment.centerRight,
      builder: (_) => BlocBuilder<MangaReaderCubit, MangaReaderLoaded>(
        bloc: reader,
        builder: (context, state) {
          final split = state.pairs.split;
          return ReaderPanel(
            reading: true,
            alignment: Alignment.centerRight,
            title: reader.book?.media.mediaType == BookMediaType.pdf ? 'PDF 设置' : '漫画设置',
            icon: Icons.tune_rounded,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ?readerWindowSettings(),
                PanelGroup(
                  reader.book == null ? '阅读方向' : '阅读方向 · 本系列',
                  ornament: Ornament.turn,
                  children: [
                    PanelOptions(
                      value: state.direction,
                      labels: const {
                        MangaDirection.auto: '自动',
                        MangaDirection.leftToRight: '从左到右',
                        MangaDirection.rightToLeft: '从右到左',
                        MangaDirection.continuous: '连续滚动',
                      },
                      onChanged: reader.setDirection,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        state.continuous
                            ? '上下滚动阅读，轻点画面打开菜单'
                            : state.rtl
                            ? '向右滑动翻到下一页'
                            : '向左滑动翻到下一页',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                PanelGroup(
                  '页面布局',
                  ornament: Ornament.layout,
                  children: [
                    if (state.continuous)
                      _stripWidth(context, reader, state)
                    else ...[
                      PanelOptions(
                        value: state.pageMode,
                        labels: const {PageMode.single: '单页', PageMode.double: '双页'},
                        onChanged: onPageModeChanged,
                      ),
                      if (state.pageMode == PageMode.double) ...[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('封面单独显示'),
                          subtitle: reader.book == null ? null : const Text('本系列共用，切换后清除本卷错页调整'),
                          value: state.pairs.coverAlone,
                          onChanged: reader.setCoverAlone,
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(split == null ? '错开双页' : '恢复双页配对'),
                          subtitle: Text(
                            split != null
                                ? '本卷第 ${split + 1} 页单独显示'
                                : state.visiblePages == 2
                                ? '将第 ${state.spreadStart + 1} 页单独显示，后续页重新配对'
                                : '翻到两页并排的位置后可调整',
                          ),
                          trailing: Icon(split == null ? Icons.flip_to_front_rounded : Icons.undo_rounded),
                          enabled: split != null || state.visiblePages == 2,
                          onTap: reader.toggleSplit,
                        ),
                      ],
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('自动裁白边'),
                        subtitle: Text(reader.book == null ? '按页去除留白，仅本次阅读生效' : '按页去除留白，本系列生效'),
                        value: state.trimMargins,
                        onChanged: reader.setTrimMargins,
                      ),
                    ],
                    if (BookTheme.of(context) != BookTheme.plain) const PaperMotionSwitch(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('固定夜间模式'),
                      value: state.fixedNightMode,
                      onChanged: reader.setFixedNightMode,
                    ),
                  ],
                ),
                if (!state.continuous)
                  PanelGroup(
                    '翻页方式',
                    ornament: Ornament.turn,
                    children: [PanelOptions(value: state.flipType, labels: FlipAnimType.labels, onChanged: reader.setFlipType)],
                  ),
                ?end?.settings(),
              ],
            ),
          );
        },
      ),
    );
  }

  static Widget _stripWidth(BuildContext context, MangaReaderCubit reader, MangaReaderLoaded state) {
    final available = MediaQuery.sizeOf(context).width;
    final width = MangaReaderLoaded.stripWidthFor(state.stripWidth, available);

    // 滑杆只显示实际宽度。回到原值时保留铺满模式或被窄窗口截短的限宽。
    int selection(double value) {
      final saved = GlobalConstant.instance.mangaStripWidth;
      final savedWidth = MangaReaderLoaded.stripWidthFor(saved, available).round();
      return value.round() == savedWidth ? saved : value.round();
    }

    return Column(
      children: [
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          overflowAlignment: OverflowBarAlignment.end,
          children: [
            const Text('阅读宽度'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: '铺满窗口',
                  onPressed: state.stripWidth == 0 ? null : () => reader.saveStripWidth(0),
                  icon: const Icon(Icons.fit_screen_rounded),
                ),
                IconButton(
                  tooltip: '恢复默认',
                  onPressed: state.stripWidth == GlobalConstant.defaultStripWidth
                      ? null
                      : () => reader.saveStripWidth(GlobalConstant.defaultStripWidth),
                  icon: const Icon(Icons.restart_alt_rounded),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Slider(
                min: min(240, available),
                max: available,
                value: width,
                onChanged: (value) => reader.previewStripWidth(selection(value)),
                onChangeEnd: (value) => reader.saveStripWidth(selection(value)),
              ),
            ),
            SizedBox(width: MediaQuery.textScalerOf(context).scale(44), child: Text('${width.round()}', textAlign: TextAlign.end)),
          ],
        ),
      ],
    );
  }
}
