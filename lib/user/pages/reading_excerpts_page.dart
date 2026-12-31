import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/db/read_bookmark_dao.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/ui/compact_search_field.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/common/ui/title_bar.dart';

typedef _Excerpt = ({ReadBookmark mark, String title, String? mediaType});

class ReadingExcerptsPage extends StatefulWidget {
  const ReadingExcerptsPage({super.key});

  @override
  State<ReadingExcerptsPage> createState() => _ReadingExcerptsPageState();
}

class _ReadingExcerptsPageState extends State<ReadingExcerptsPage> {
  final _query = TextEditingController();
  late final _stream = DriftDB.instance.readBookmarkDao.watchAll();
  final _selected = <int>{};
  String? _book;
  String? _kind;
  DateTimeRange? _dates;
  bool _selecting = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  String _type(ReadBookmark mark) => mark.kind == 'bookmark' ? '书签' : '划线';
  String _position(_Excerpt item) => item.mark.locator == null && item.mediaType != 'application/epub+zip'
      ? '第 ${item.mark.position + 1} 页'
      : '${item.mark.positionName ?? '第 ${item.mark.position + 1} 章'}${item.mark.location == null ? ' · 约在本章' : ''}';

  Future<void> _export(List<_Excerpt> rows) async {
    final groups = <String, List<_Excerpt>>{};
    for (final item in rows.where((item) => _selected.contains(item.mark.id))) {
      groups.putIfAbsent(item.mark.bookId, () => []).add(item);
    }
    final text = StringBuffer('# 阅读摘录\n');
    for (final group in groups.entries) {
      text.writeln('\n## ${group.value.first.title}\n\n图书 ID：${group.key}\n');
      for (final item in group.value) {
        text.writeln('### ${_position(item)}\n\n${_type(item.mark)} · ${_date(item.mark.createdAt)}\n');
        for (final line in item.mark.content.split('\n')) {
          text.writeln('> $line');
        }
        final location = item.mark.locator == null ? null : jsonDecode(item.mark.locator!);
        if (location is Map && (location['prefix'] is String || location['suffix'] is String)) {
          text.writeln('\n上下文：${location['prefix'] ?? ''}【${item.mark.content}】${location['suffix'] ?? ''}');
        }
        text.writeln();
      }
    }
    try {
      final uri = await FilePicker.saveFile(
        dialogTitle: '导出阅读摘录',
        fileName: '阅读摘录.md',
        bytes: utf8.encode(text.toString()),
        mimeType: 'text/markdown',
        windowsOptions: const WindowsOptions(saveExtensions: ['md']),
      );
      if (uri != null) SmartDialog.showToast('阅读摘录已导出');
    } catch (error) {
      SmartDialog.showToast('导出阅读摘录失败');
    }
  }

  void _filters(List<_Excerpt> rows) {
    final titles = {for (final row in rows) row.mark.bookId: row.title};
    final seen = <String>{};
    final duplicates = titles.values.where((title) => !seen.add(title)).toSet();
    final books = <String?, String>{
      null: '全部图书',
      for (final MapEntry(key: id, value: title) in titles.entries)
        id: duplicates.contains(title) ? '$title（$id）' : title,
    };
    showDialog<void>(
      context: context,
      animationStyle: UiMotion.dialog(context),
      useSafeArea: false,
      builder: (_) => Align(
        alignment: Alignment.centerRight,
        child: StatefulBuilder(
          builder: (context, update) {
            void change(VoidCallback action) {
              update(action);
              setState(_selected.clear);
            }

            Widget filter(String label, String? value, Map<String?, String> options, ValueChanged<String?> select) {
              return LayoutBuilder(
                builder: (context, bounds) => GlassMenuButton<String?>(
                  context,
                  tooltip: '选择$label',
                  position: PopupMenuPosition.under,
                  borderRadius: BorderRadius.circular(16),
                  constraints: BoxConstraints.tightFor(width: bounds.maxWidth),
                  items: [
                    for (final option in options.entries)
                      CheckedPopupMenuItem(
                        height: GlassMenuButton.compactHeight,
                        checked: option.key == value,
                        onTap: () => change(() => select(option.key)),
                        child: Text(option.value, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.expand_more_rounded)),
                    child: Text(options[value] ?? options[null]!, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              );
            }

            return ReaderPanel(
              onClose: () => Navigator.pop(context),
              title: '筛选摘录',
              icon: Icons.filter_alt_outlined,
              alignment: Alignment.centerRight,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  filter('图书', _book, books, (value) => _book = value),
                  const SizedBox(height: 16),
                  filter(
                    '类型',
                    _kind,
                    const {null: '全部类型', 'bookmark': '书签', 'highlight': '划线'},
                    (value) => _kind = value,
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    icon: const Icon(Icons.date_range),
                    label: Text(_dates == null ? '选择日期范围' : '${_date(_dates!.start)} — ${_date(_dates!.end)}'),
                    onPressed: () async {
                      final dates = await showDateRangePicker(
                        context: context,
                        firstDate: rows.isEmpty ? DateTime.now() : rows.last.mark.createdAt,
                        lastDate: DateTime.now(),
                        initialDateRange: _dates,
                      );
                      if (dates != null && mounted) change(() => _dates = dates);
                    },
                  ),
                  TextButton(
                    onPressed: () {
                      change(() {
                        _book = null;
                        _kind = null;
                        _dates = null;
                      });
                      Navigator.pop(context);
                    },
                    child: const Text('清空筛选'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: StreamBuilder<List<_Excerpt>>(
      stream: _stream,
      builder: (context, snapshot) {
        final rows = snapshot.data ?? [];
        final query = _query.text.trim().toLowerCase();
        final until = _dates == null ? null : DateUtils.addDaysToDate(_dates!.end, 1);
        final result = rows
            .where(
              (item) =>
                  (_book == null || item.mark.bookId == _book) &&
                  (_kind == null || item.mark.kind == _kind) &&
                  (query.isEmpty || item.mark.content.toLowerCase().contains(query)) &&
                  (until == null ||
                      (!item.mark.createdAt.isBefore(_dates!.start) && item.mark.createdAt.isBefore(until))),
            )
            .toList();
        final allSelected = _selecting && result.isNotEmpty && result.every((item) => _selected.contains(item.mark.id));
        final filtered = _book != null || _kind != null || _dates != null;
        final page = Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(top: TitleBar.totalHeight),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 10, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: CompactSearchField(
                            controller: _query,
                            hint: '搜索摘录原文',
                            onChanged: (_) => setState(_selected.clear),
                          ),
                        ),
                        IconButton(
                          tooltip: filtered ? '筛选中' : '筛选',
                          onPressed: () => _filters(rows),
                          icon: UiMotion.swap(
                            context,
                            filtered,
                            Icon(
                              filtered ? Icons.filter_alt : Icons.filter_alt_outlined,
                              color: filtered ? Theme.of(context).colorScheme.primary : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        if (!_selecting)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Text(
                                '${filtered ? '已筛选 · ' : ''}共 ${result.length} 条摘录',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ),
                        TextButton(
                          onPressed: () => setState(() {
                            _selecting = !_selecting;
                            _selected.clear();
                          }),
                          child: Text(_selecting ? '取消' : '多选'),
                        ),
                        if (_selecting) ...[
                          TextButton(
                            onPressed: result.isEmpty
                                ? null
                                : () => setState(() {
                                    if (allSelected) {
                                      _selected.clear();
                                    } else {
                                      _selected.addAll(result.map((item) => item.mark.id));
                                    }
                                  }),
                            child: Text(allSelected ? '取消全选' : '全选'),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _selected.isEmpty ? null : () => _export(result),
                            icon: const Icon(Icons.file_download_outlined, size: 18),
                            label: UiMotion.swap(context, _selected.length, Text('导出（${_selected.length}）')),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: snapshot.hasError
                        ? const Center(child: Text('读取摘录失败'))
                        : !snapshot.hasData
                        ? const PageLoadingView()
                        : result.isEmpty
                        ? const Center(child: Text('暂无符合条件的摘录'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                            itemCount: result.length,
                            itemBuilder: (context, index) {
                              final item = result[index];
                              void toggle() => setState(() {
                                _selecting = true;
                                if (!_selected.add(item.mark.id)) _selected.remove(item.mark.id);
                              });
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: GlassSurface(
                                  child: ListTile(
                                    leading: _selecting
                                        ? Checkbox(value: _selected.contains(item.mark.id), onChanged: (_) => toggle())
                                        : null,
                                    title: Text(item.title),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${_position(item)} · ${_type(item.mark)} · ${_date(item.mark.createdAt)}',
                                          ),
                                          const SizedBox(height: 8),
                                          Text(item.mark.content),
                                        ],
                                      ),
                                    ),
                                    onLongPress: toggle,
                                    onTap: _selecting
                                        ? toggle
                                        : () => BookAgent.instance.openReader(
                                            context,
                                            bookId: item.mark.bookId,
                                            incognito: false,
                                            bookmark: item.mark,
                                          ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            const TitleBar(title: '阅读摘录'),
          ],
        );
        return BackdropGroup(child: page);
      },
    ),
  );
}
