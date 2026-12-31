import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/views/epub_link.dart';

final _canTranslate = _supportsTranslation();

bool _supportsTranslation() {
  final version = RegExp(r'(\d+)\.(\d+)').firstMatch(Platform.operatingSystemVersion);
  if (version == null) return false;
  final major = int.parse(version[1]!);
  return major > 17 || (major == 17 && int.parse(version[2]!) >= 4);
}

Widget readerSelectionMenu({
  required BuildContext context,
  required EpubReaderBaseCubit reader,
  required EpubJump jump,
  required String content,
  required Map<String, dynamic>? searchStart,
  String? copyText,
  required String? Function() searchQuery,
  bool containsImage = false,
  required ReadBookmark? highlight,
  VoidCallback? onHighlight,
  required VoidCallback clear,
  required TextSelectionToolbarAnchors anchors,
  VoidCallback? selectAll,
}) {
  final selection = content.replaceAll('\uFFFC', '');
  final text = selection.trim();
  if (text.isEmpty) return const SizedBox.shrink();
  final singleBlock = !containsImage && !content.contains(RegExp(r'[\r\n\t\uFFFC]'));

  final entry = singleBlock ? reader.glossary.lookup(text) : null;

  void finish(VoidCallback action) {
    clear();
    action();
  }

  final colors = Theme.of(context).colorScheme;
  final accent = highlight == null ? colors.primary : colors.error;
  final more = <String, VoidCallback>{
    '全选': ?selectAll,
    if (Platform.isIOS) ...{
      '查询': () => SystemChannels.platform.invokeMethod('LookUp.invoke', text),
      if (_canTranslate) '翻译': () => SystemChannels.platform.invokeMethod('Translate.invoke', text),
      '搜索网页': () => SystemChannels.platform.invokeMethod('SearchWeb.invoke', text),
    },
    if (Platform.isAndroid || Platform.isIOS) '分享': () => SystemChannels.platform.invokeMethod('Share.invoke', text),
  };

  Widget action(String label, VoidCallback? onTap, {IconData? icon, Color? emphasis}) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: emphasis ?? colors.onSurface,
        backgroundColor: emphasis?.withValues(alpha: .10),
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 17), const SizedBox(width: 5)],
          Text(label),
        ],
      ),
    );
  }

  bool expanded = false;
  return StatefulBuilder(
    builder: (_, setMenuState) => TextSelectionToolbar(
      anchorAbove: anchors.primaryAnchor,
      anchorBelow: anchors.secondaryAnchor ?? anchors.primaryAnchor,
      toolbarBuilder: (_, child) => GlassSurface(
        tone: GlassTone.overlay,
        radius: 17,
        child: Stack(
          children: [
            Positioned(
              right: 0,
              bottom: 0,
              child: Opacity(opacity: .55, child: const ThemeMark(Ornament.appearance, size: Size(92, 23))),
            ),
            Padding(padding: const EdgeInsets.all(4), child: child),
          ],
        ),
      ),
      children: expanded
          ? [
              IconButton(
                tooltip: '返回',
                icon: BarIcon.back(context),
                onPressed: () => setMenuState(() => expanded = false),
              ),
              for (final item in more.entries) action(item.key, item.value),
            ]
          : [
              if (!reader.temporary)
                action(
                  highlight == null ? '划线' : '取消划线',
                  highlight == null ? onHighlight : () => finish(() => BookAgent.instance.deleteBookmark(highlight)),
                  icon: highlight == null ? Icons.border_color_outlined : Icons.format_clear_rounded,
                  emphasis: accent,
                ),
              action(
                '复制',
                () => finish(
                  () => Clipboard.setData(ClipboardData(text: copyText?.replaceAll('\uFFFC', '') ?? selection)),
                ),
                icon: Icons.copy_rounded,
              ),
              action(
                '书内搜索',
                () => finish(() => reader.searchSelection(searchQuery() ?? text, searchStart)),
                icon: Icons.search_rounded,
              ),
              if (entry != null)
                action(
                  '查阅资料',
                  () => finish(() => showGlossaryCard(context, reader, entry, jump)),
                  icon: Icons.menu_book_rounded,
                ),
              if (more.length == 1 && selectAll != null)
                action('全选', selectAll, icon: Icons.select_all_rounded)
              else if (more.isNotEmpty)
                IconButton(
                  tooltip: '更多',
                  icon: BarIcon.moreMenu(context),
                  onPressed: () => setMenuState(() => expanded = true),
                ),
            ],
    ),
  );
}

void showHighlightMenu({
  required BuildContext context,
  required ContextMenuController menu,
  required EpubReaderBaseCubit reader,
  required EpubJump jump,
  required ReadBookmark mark,
  required Map<String, dynamic>? searchStart,
  String? copyText,
  required String? Function() searchQuery,
  required TextSelectionToolbarAnchors anchors,
}) {
  menu.show(
    context: context,
    contextMenuBuilder: (_) => readerSelectionMenu(
      context: context,
      reader: reader,
      jump: jump,
      content: mark.content,
      searchStart: searchStart,
      copyText: copyText,
      searchQuery: searchQuery,
      highlight: mark,
      clear: menu.remove,
      anchors: anchors,
    ),
  );
}
