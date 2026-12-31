import 'dart:io';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/db/local_reading.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/ui/compact_search_field.dart';
import 'package:komga_reader/common/ui/confirm_action.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sql;

class RecentFilesPage extends StatefulWidget {
  const RecentFilesPage({super.key});

  @override
  State<RecentFilesPage> createState() => _RecentFilesPageState();
}

class _RecentFilesPageState extends State<RecentFilesPage> {
  final _search = TextEditingController();
  String _type = '';
  int _limit = 50;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _remove([sql.Row? row]) async {
    final confirmed = await confirmAction(
      context,
      title: row == null ? '清空最近打开' : '移除记录',
      message: row == null ? '将移除所有本地文件的打开记录和阅读进度，保留原文件。' : '将移除《${row['title']}》的打开记录和阅读进度，保留原文件。',
      action: row == null ? '清空' : '移除',
      destructive: true,
    );
    if (!confirmed) return;
    if (row == null) {
      LocalReading.clear();
    } else {
      LocalReading.remove(row['id']);
    }
  }

  Future<void> _reveal(String path) async {
    if (Platform.isMacOS) return BookAgent.localChannel.invokeMethod<void>('reveal', path);
    try {
      final command = Platform.isWindows ? 'explorer.exe' : 'xdg-open';
      await Process.start(command, [p.dirname(path)], mode: ProcessStartMode.detached);
    } on ProcessException {
      SmartDialog.showNotify(msg: '无法打开所在文件夹', notifyType: NotifyType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = GlobalConstant.instance;
    final query = _search.text.trim();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          TitleBar(
            title: '最近打开',
            actions: [
              IconButton(
                tooltip: '打开本地图书',
                icon: const Icon(Icons.folder_open_rounded),
                onPressed: () => BookAgent.instance.openLocalBook(context),
              ),
              GlassMenuButton<String>(
                context,
                tooltip: '更多',
                items: [
                  CheckedPopupMenuItem(value: 'remember', checked: prefs.rememberLocalProgress, child: const Text('记住本地文件阅读进度')),
                  const PopupMenuItem(value: 'clear', child: Text('清空最近打开')),
                ],
                onSelected: (value) {
                  if (value == 'clear') {
                    _remove();
                  } else {
                    setState(() => prefs.rememberLocalProgress = !prefs.rememberLocalProgress);
                  }
                },
                child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.more_horiz_rounded)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: CompactSearchField(controller: _search, hint: '搜索书名或文件名', onChanged: (_) => setState(() => _limit = 50)),
                ),
                const SizedBox(width: 12),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: '', label: Text('全部')),
                    ButtonSegment(value: 'epub', label: Text('EPUB')),
                    ButtonSegment(value: 'manga', label: Text('漫画')),
                  ],
                  selected: {_type},
                  onSelectionChanged: (values) => setState(() {
                    _type = values.single;
                    _limit = 50;
                  }),
                ),
              ],
            ),
          ),
          if (!prefs.rememberLocalProgress) const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('已关闭进度记忆，打开文件将从头阅读')),
          Expanded(
            child: StreamBuilder(
              stream: LocalReading.changes,
              builder: (context, _) {
                final rows = LocalReading.recent(query, _type.isEmpty ? null : _type, _limit + 1);
                if (rows.isEmpty) {
                  final filtering = query.isNotEmpty || _type.isNotEmpty;
                  return CommonEmptyView(search: filtering, hintText: filtering ? '没有匹配的文件' : '还没有打开过本地图书');
                }
                return BackdropGroup(
                  child: ListView.separated(
                    key: ValueKey((query, _type)),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => i == _limit
                        ? TextButton(onPressed: () => setState(() => _limit += 50), child: const Text('加载更多'))
                        : _file(rows[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _file(sql.Row row) {
    final String path = row['path'];
    final String chapter = row['chapter'] ?? '';
    final time = DateTime.fromMillisecondsSinceEpoch(row['last_read']).toString().substring(0, 16);
    final percent = (row['progress'] * 100).floor();
    final colors = Theme.of(context).colorScheme;
    return GlassSurface(
      child: ListTile(
        isThreeLine: true,
        onTap: () => BookAgent.instance.openLocalBook(context, path),
        leading: Icon(row['media_type'] == 'epub' ? Icons.menu_book_rounded : Icons.collections_outlined, color: colors.primary),
        title: Text(row['title'], maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tooltip(
              message: path,
              child: Text(row['filename'], maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Text(['$percent%', if (chapter.isNotEmpty) chapter, time].join('  ·  '), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: GlassMenuButton<String>(
          context,
          tooltip: '文件操作',
          items: const [
            PopupMenuItem(value: 'reveal', child: Text('打开所在文件夹')),
            PopupMenuItem(value: 'remove', child: Text('移除记录')),
          ],
          onSelected: (value) => value == 'remove' ? _remove(row) : _reveal(path),
          child: const Padding(padding: EdgeInsets.all(10), child: Icon(Icons.more_horiz_rounded)),
        ),
      ),
    );
  }
}
