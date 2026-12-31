import 'dart:async';

import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/ui/compact_search_field.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/models/epub_search.dart';
import 'package:komga_reader/read/views/bookmark_list.dart';

part 'epub_search_panel.dart';

class EpubLeftDrawer extends StatefulWidget {
  final EpubManifest manifest;
  final int? currentChapter;
  final EpubReaderBaseCubit? reader;
  final ValueChanged<EpubSearchHit>? onMatch;
  final ValueChanged<ReadBookmark>? onBookmark;
  final int initialTabIndex;

  const EpubLeftDrawer._(
    this.manifest,
    this.currentChapter, {
    this.reader,
    this.onMatch,
    this.onBookmark,
    this.initialTabIndex = 0,
  });

  Future<({int index, String href})?> _open(BuildContext context) =>
      ReaderPanel.show<({int index, String href})>(
        context,
        alignment: Alignment.centerLeft,
        builder: (_) => this,
      );

  static Future<String?> pickChapter(BuildContext context, EpubManifest manifest, {int? currentChapter}) async {
    return (await EpubLeftDrawer._(manifest, currentChapter)._open(context))?.href;
  }

  static Future<void> show(BuildContext context, {
    required EpubReaderBaseCubit reader,
    required void Function(int chapter, String anchor) onChapterSelected,
    required ValueChanged<EpubSearchHit> onMatch,
    required ValueChanged<ReadBookmark> onBookmark,
    int initialTabIndex = 0,
  }) async {
    final chapter = await EpubLeftDrawer._(
      reader.manifest,
      reader.curIndex.chapter,
      reader: reader,
      onMatch: onMatch,
      onBookmark: onBookmark,
      initialTabIndex: initialTabIndex,
    )._open(context);
    if (chapter != null) onChapterSelected(chapter.index, EpubManifest.anchorOf(chapter.href));
  }

  @override
  State<EpubLeftDrawer> createState() => _EpubLeftDrawerState();
}

class _EpubLeftDrawerState extends State<EpubLeftDrawer> with SingleTickerProviderStateMixin {
  TabController? _tabs;
  bool _filtering = false;

  @override
  void initState() {
    super.initState();
    if (widget.reader case final reader?) {
      _tabs = TabController(length: reader.temporary ? 2 : 3, initialIndex: widget.initialTabIndex, vsync: this)
        ..addListener(_tabChanged);
    }
  }

  void _tabChanged() {
    if (!_tabs!.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final toc = _TocList(manifest: widget.manifest, currentChapter: widget.currentChapter, filtering: _filtering);
    final reader = widget.reader;
    return ReaderPanel(
      reading: true,
      title: widget.manifest.metadata.title,
      icon: Icons.menu_book_rounded,
      alignment: Alignment.centerLeft,
      action: (_tabs?.index ?? 0) == 0
          ? IconButton(
              tooltip: _filtering ? '收起筛选' : '筛选目录',
              icon: UiMotion.swap(
                context,
                _filtering,
                Icon(_filtering ? Icons.search_off_rounded : Icons.search_rounded, size: 21),
              ),
              onPressed: () => setState(() => _filtering = !_filtering),
            )
          : null,
      child: reader == null ? toc : _readerTabs(reader, toc),
    );
  }

  Widget _readerTabs(EpubReaderBaseCubit reader, Widget toc) {
    return BlocSelector<EpubReaderBaseCubit, BaseState, List<ReadBookmark>>(
      bloc: reader,
      selector: (_) => reader.bookmarks,
      builder: (context, marks) => ReaderPanelTabs(
        controller: _tabs,
        tabs: {
          '目录': toc,
          if (!reader.temporary)
            '书签  ${marks.length}': BookmarkList.epub(
              items: marks,
              chapterTitle: widget.manifest.chapterTitle,
              onSelected: widget.onBookmark!,
            ),
          '搜索': _BookSearch(reader, widget.onMatch!, widget.initialTabIndex == _tabs!.length - 1),
        },
      ),
    );
  }
}

class _TocList extends StatefulWidget {
  final EpubManifest manifest;
  final int? currentChapter;
  final bool filtering;

  const _TocList({required this.manifest, required this.currentChapter, required this.filtering});

  @override
  State<_TocList> createState() => _TocListState();
}

class _TocListState extends State<_TocList> with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late final AnimationController _fold;
  late final _progress = _fold.drive(CurveTween(curve: Curves.easeInOutCubic));
  EpubTocItem? _animating;

  final _filter = TextEditingController();
  final _filterFocus = FocusNode();
  List<EpubTocItem>? _filtered;
  // SmartDialog 的浮层在页面路由外，目录列表需要自己的 PageStorage。
  final _storage = PageStorageBucket();
  final _expanded = Set<EpubTocItem>.identity();
  final _scroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  late final EpubTocItem? _currentItem;
  late final int _initialIndex;
  double? _initialAlignment;
  late List<(EpubTocItem, int)> _rows;

  @override
  void initState() {
    super.initState();
    _fold = AnimationController(duration: UiMotion.enter, reverseDuration: UiMotion.quick, vsync: this);
    _currentItem = widget.manifest.tocItemAt(widget.currentChapter);
    if (_currentItem != null) widget.manifest.toc.any(_expandCurrentPath);
    _rows = _visibleRows(widget.manifest.toc, 0).toList();
    _initialIndex = _currentItem == null ? 0 : _rows.indexWhere((row) => identical(row.$1, _currentItem));
  }

  @override
  void didUpdateWidget(_TocList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filtering == widget.filtering) return;
    if (widget.filtering) {
      _filterFocus.requestFocus();
    } else {
      _filter.clear();
      _filtered = null;
    }
  }

  @override
  void dispose() {
    _filterFocus.dispose();
    _filter.dispose();
    _fold.dispose();
    super.dispose();
  }

  bool _expandCurrentPath(EpubTocItem item) {
    if (!identical(item, _currentItem) && !(item.children?.any(_expandCurrentPath) ?? false)) return false;
    _expanded.add(item);
    return true;
  }

  Iterable<(EpubTocItem, int)> _visibleRows(List<EpubTocItem> items, int depth) sync* {
    for (final item in items) {
      yield (item, depth);
      if (item.children != null && _expanded.contains(item)) {
        yield* _visibleRows(item.children!, depth + 1);
      }
    }
  }

  void _toggle(EpubTocItem item, int index) {
    final reversing = identical(item, _animating);
    if (_animating != null && !reversing) return;
    if (!reversing) {
      // 展开和折叠都会改变后续行号，保持点击的父项位置不变。
      final row = _positions.itemPositions.value.where((position) => position.index == index).firstOrNull;
      if (row == null) return;
      _scroll.jumpTo(index: index, alignment: row.itemLeadingEdge.clamp(0.0, 1.0));
    }
    final opening = !_expanded.contains(item);
    final animate = !MediaQuery.disableAnimationsOf(context);
    setState(() {
      if (opening) {
        _expanded.add(item);
      } else {
        _expanded.remove(item);
      }
      _animating = animate ? item : null;
      if (!animate || !opening) _rows = _visibleRows(widget.manifest.toc, 0).toList();
    });
    if (!animate) return;
    final motion = opening ? _fold.forward(from: reversing ? null : 0) : _fold.reverse(from: reversing ? null : 1);
    motion.then(
      (_) => setState(() {
        _animating = null;
        if (opening) _rows = _visibleRows(widget.manifest.toc, 0).toList();
      }),
    );
  }

  void _select(EpubTocItem item, int index) {
    final chapter = widget.manifest.chapterIndexForHref(item.href);
    if (chapter != -1) {
      ReaderPanel.dismiss(context, (index: chapter, href: item.href));
    } else if (_filtered == null && item.children?.isNotEmpty == true) {
      _toggle(item, index);
    } else {
      ReaderWindow.notice('找不到对应章节', type: NotifyType.warning, context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final filtered = _filtered;
    return Column(
      children: [
        if (widget.filtering)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: CompactSearchField(
              controller: _filter,
              hint: '筛选目录',
              focusNode: _filterFocus,
              onChanged: (value) {
                final query = value.trim().toLowerCase();
                setState(() => _filtered = query.isEmpty ? null : _matches(widget.manifest.toc, query).toList());
              },
            ),
          ),
        Expanded(
          child: PageStorage(
            bucket: _storage,
            child: filtered == null
                ? LayoutBuilder(builder: _buildList)
                : filtered.isEmpty
                ? const _SearchHint('没有匹配的章节')
                : ListView.builder(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(10, 0, 10, MediaQuery.viewInsetsOf(context).bottom),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) => _buildRow(context, filtered[i], 0, i),
                  ),
          ),
        ),
      ],
    );
  }

  Iterable<EpubTocItem> _matches(List<EpubTocItem> items, String query) sync* {
    for (final item in items) {
      if (item.title.toLowerCase().contains(query) && item.href.isNotEmpty) yield item;
      if (item.children != null) yield* _matches(item.children!, query);
    }
  }

  Widget _buildList(BuildContext context, BoxConstraints constraints) {
    final rowHeight = MediaQuery.textScalerOf(context).scale(15) * 1.35 + 24;
    final height = constraints.maxHeight;
    // initialAlignment 对齐行顶，短目录不额外留白。
    _initialAlignment ??= ((height - rowHeight) / 2).clamp(0.0, _initialIndex * rowHeight) / height;
    return ScrollablePositionedList.builder(
      key: const PageStorageKey('epub-toc'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      itemScrollController: _scroll,
      itemPositionsListener: _positions,
      initialScrollIndex: _initialIndex,
      initialAlignment: _initialAlignment!,
      itemCount: _rows.length,
      itemBuilder: (context, index) {
        final (item, depth) = _rows[index];
        final parent = _buildRow(context, item, depth, index);
        if (!identical(item, _animating)) return parent;
        // 过渡期间只构建一屏子项，结束后交还列表按需构建。
        final children = _visibleRows(item.children!, depth + 1).take((height / rowHeight).ceil());
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            parent,
            SizeTransition(
              sizeFactor: _progress,
              alignment: Alignment.topCenter,
              child: FadeTransition(
                opacity: _progress,
                child: IgnorePointer(
                  child: Column(
                    children: [for (final (child, level) in children) _buildRow(context, child, level, index)],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRow(BuildContext context, EpubTocItem item, int depth, int index) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = identical(item, _currentItem);
    final expanded = _expanded.contains(item);
    return Padding(
      padding: EdgeInsets.only(left: depth * 16.0),
      child: Material(
        color: selected ? colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _select(item, index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (selected)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(Icons.bookmark_rounded, size: 17, color: colorScheme.primary),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      item.title,
                      style: platformTextStyle(
                        fontSize: 15,
                        height: 1.35,
                        color: selected ? colorScheme.onPrimaryContainer : colorScheme.onSurface,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
                if (_filtered == null && item.children?.isNotEmpty == true)
                  IconButton(
                    tooltip: expanded ? '收起' : '展开',
                    onPressed: () => _toggle(item, index),
                    icon: identical(item, _animating)
                        ? RotationTransition(
                            turns: _progress.drive(Tween(begin: 0.0, end: .25)),
                            child: const Icon(Icons.chevron_right_rounded),
                          )
                        : Icon(expanded ? Icons.expand_more_rounded : Icons.chevron_right_rounded),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
