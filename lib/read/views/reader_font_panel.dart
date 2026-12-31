import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/ui/compact_search_field.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/confirm_action.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/utils/reader_fonts.dart';
import 'package:material_ui/material_ui.dart';

class ReaderFontPanel extends StatefulWidget {
  const ReaderFontPanel({super.key});

  @override
  State<ReaderFontPanel> createState() => _ReaderFontPanelState();
}

class _ReaderFontPanelState extends State<ReaderFontPanel> {
  final _copies = ReaderFonts.copies;
  final _fontSize = GlobalConstant.instance.epubReaderUiSettings.fontSize;
  late final _system = ReaderFonts.system();
  final _search = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _choose([String? family]) async {
    setState(() => _busy = true);
    try {
      if (family == null) {
        family = await ReaderFonts.pick();
        if (!mounted || family == null) return;
        if (_copies.contains(family)) ReaderWindow.notice('已使用同名字体，替换前请先移除原副本', context: context);
      } else {
        await ReaderFonts.load(family);
      }
      if (!mounted) return;
      ReaderFonts.selected = family;
      ReaderPanel.dismiss(context);
    } catch (_) {
      if (!mounted) return;
      ReaderWindow.notice(
        family == null ? '导入失败，请选择有效的 TTF 或 OTF 单字体文件' : '无法加载所选字体',
        type: NotifyType.error,
        context: context,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(String family) async {
    if (!await confirmAction(
      context,
      title: '移除字体',
      message: '移除「${ReaderFonts.label(family)}」在应用内的副本？原文件会保留。',
      action: '移除',
      destructive: true,
    )) {
      return;
    }
    try {
      await ReaderFonts.remove(family);
      if (mounted) setState(() => _copies.remove(family));
    } catch (e) {
      if (mounted) ReaderWindow.notice('移除字体失败', type: NotifyType.error, context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final query = _search.text.trim().toLowerCase();
    return ReaderPanel(
      reading: true,
      alignment: Alignment.centerRight,
      title: '正文字体',
      icon: Icons.font_download_outlined,
      action: TextButton.icon(
        onPressed: _busy ? null : () => _choose(),
        icon: const Icon(Icons.file_open_outlined, size: 18),
        label: const Text('导入'),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: CompactSearchField(
              controller: _search,
              hint: '搜索字体名称',
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: FutureBuilder<List<String>>(
              future: _system,
              builder: (context, snapshot) {
                final selected = ReaderFonts.selected;
                final fonts = {'', selected, ..._copies, ...?snapshot.data}
                    .where(
                      (name) =>
                          name.toLowerCase().contains(query) || ReaderFonts.label(name).toLowerCase().contains(query),
                    )
                    .toList();
                if (fonts.isEmpty && snapshot.hasData) return const Center(child: Text('未找到匹配的字体'));
                return ListView.builder(
                  key: ValueKey(query),
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                  itemCount: fonts.length + 1,
                  itemBuilder: (_, i) {
                    if (i == fonts.length) {
                      if (snapshot.hasError) return const Center(child: Text('无法读取系统字体，仍可导入本地字体'));
                      return snapshot.hasData ? const SizedBox.shrink() : const LinearProgressIndicator();
                    }
                    final name = fonts[i];
                    final imported = ReaderFonts.imported(name);
                    final family = ReaderFonts.familyFor(name);
                    final active = name == selected;
                    return ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      selected: active,
                      selectedTileColor: colors.primaryContainer,
                      selectedColor: colors.onPrimaryContainer,
                      onTap: _busy ? null : () => _choose(name),
                      title: Text(ReaderFonts.label(name), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: family == null
                          ? Text(imported ? '已导入 · 点按应用' : '系统字体 · 点按应用')
                          : Text(
                              '黄昏落雪 Aa 22',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontFamily: name.isEmpty ? null : family, fontSize: _fontSize),
                            ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (active) const Icon(Icons.check_rounded),
                          if (imported)
                            IconButton(
                              tooltip: '移除字体',
                              onPressed: _busy ? null : () => _remove(name),
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
