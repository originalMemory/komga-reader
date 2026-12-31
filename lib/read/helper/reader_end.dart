import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/browse/helper/filter_storage.dart';
import 'package:komga_reader/browse/models/sort_field.dart';
import 'package:komga_reader/browse/models/common_list.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/router/app_router.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/read/views/reader_end_dialog.dart';
import 'package:komga_reader/read/helper/mobile_reading.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/models/novel_read_config.dart';

class ReaderEnd {
  final Book book;
  final bool incognito;
  final _repo = KomgaRepo();
  final _box = GlobalConstant.instance.commonBox;
  bool _busy = false;

  ReaderEnd(this.book, this.incognito);

  bool get _epub => book.media.mediaType == BookMediaType.epubZip;
  String get _prefix => _epub ? 'epub' : 'manga';
  String _key(String name) => '$_prefix.end.$name';
  String get _filterKey => GlobalConstant.instance.endFilterKey(_prefix, book.libraryId);
  bool get _filtered => _box.get(_filterKey, defaultValue: false);
  bool _option(String name, [bool fallback = false]) => _box.get(_key(name), defaultValue: fallback);
  bool get _jump => _option('jump');
  bool get _confirm => _option('confirm', true);
  bool get _random => _option('random');
  bool _enabled(NextBookSource source) => _option(source.name, true);
  List<NextBookSource> get _priority {
    final names = _box.get(_key('priority'), defaultValue: const []) as List;
    final sources = NextBookSource.values.asNameMap();
    return <NextBookSource>{for (final name in names) ?sources[name], ...NextBookSource.values}.toList();
  }

  Widget settings() => StatefulBuilder(
    builder: (context, refresh) {
      void save(String key, Object value) => refresh(() {
        _box.put(_key(key), value);
      });
      final sources = _priority;
      final onlyOne = sources.where(_enabled).length == 1;
      Widget prompt(String name, String title, String subtitle) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(subtitle),
        value: _option(name),
        onChanged: (v) => save(name, v),
      );
      return PanelGroup(
        '阅读结束',
        ornament: Ornament.success,
        children: [
          const Text('末页继续翻页'),
          const SizedBox(height: 8),
          PanelOptions(value: _jump, labels: const {false: '停在末页', true: '触发跳转'}, onChanged: (v) => save('jump', v)),
          if (_jump) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('跳转前弹窗确认'),
              value: _confirm,
              onChanged: (v) => save('confirm', v),
            ),
            PanelOptions(value: _random, labels: const {false: '顺序', true: '随机'}, onChanged: (v) => save('random', v)),
            const SizedBox(height: 16),
            const Text('下一本来源优先级'),
            Text('拖动右侧手柄排序，按从上到下的顺序查找', style: Theme.of(context).textTheme.bodySmall),
            ReorderableListView(
              shrinkWrap: true,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              proxyDecorator: (child, _, animation) {
                final colors = Theme.of(context).colorScheme;
                final tile = Material(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                  child: child,
                );
                if (MediaQuery.disableAnimationsOf(context)) return tile;
                return ScaleTransition(
                  scale: Tween(begin: 1.0, end: 1.025).animate(animation),
                  child: tile,
                );
              },
              onReorderItem: (from, to) {
                sources.insert(to, sources.removeAt(from));
                save('priority', sources.map((s) => s.name).toList());
              },
              children: [
                for (final (index, source) in sources.indexed)
                  ListTile(
                    key: ValueKey(source),
                    contentPadding: EdgeInsets.zero,
                    leading: Switch(
                      value: _enabled(source),
                      onChanged: onlyOne && _enabled(source) ? null : (v) => save(source.name, v),
                    ),
                    title: Text(source.label),
                    trailing: ReorderableDragStartListener(
                      index: index,
                      child: const SizedBox.square(dimension: 44, child: Icon(Icons.drag_handle_rounded)),
                    ),
                  ),
              ],
            ),
            if (_enabled(NextBookSource.library))
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('库内跳转使用当前筛选'),
                value: _filtered,
                onChanged: (v) => refresh(() {
                  _box.put(_filterKey, v);
                }),
              ),
            if (!_confirm) ...[
              const Divider(),
              const Text('静默跳转前提醒（无痕阅读除外）'),
              prompt('askCollection', '未收藏时提示添加', '仅在系列末卷或单行本读完时检查'),
              prompt('askReadList', '未加入阅读列表时提示添加', '每本书读完时检查'),
            ],
          ],
        ],
      );
    },
  );

  bool _matches(Book candidate) {
    final type = candidate.media.mediaType;
    return candidate.id != book.id &&
        !candidate.deleted &&
        (book.media.mediaType.isManga ? type.isManga : type == book.media.mediaType);
  }

  Future<Book?> _libraryNext() async {
    final conditions = <Map<String, dynamic>>[];
    var order = 'lastModifiedDate,desc';
    if (_filtered) {
      final filter = FilterStorage.restore(book.libraryId, 'books', bookSortFields);
      final filters = await _repo.resolveFilter(
        filter,
        book.libraryId,
        genres: FilterStorage.usesGenres(book.libraryId),
        books: true,
      );
      if (filters == null) return null;
      conditions.addAll(filters);
      order = filter.sortInfo.toSortString();
    }
    return _pick(
      (page) => _repo.getBooksList(
        libraryIds: [book.libraryId],
        additionalConditions: conditions,
        sort: order,
        page: page,
        size: 500,
      ),
    );
  }

  Future<Book?> _pick(Future<BookList> Function(int) load) async {
    Book? pick;
    var found = false;
    var count = 0;
    final random = _random ? Random() : null;
    for (var page = 0; ; page++) {
      final result = await load(page);
      for (final candidate in result.content) {
        if (candidate.id == book.id) found = true;
        if (!_matches(candidate)) continue;
        if (random != null) {
          // 跨分页等概率抽取，无需保留整个书库。
          if (random.nextInt(++count) == 0) pick = candidate;
        } else {
          if (found) return candidate;
          pick ??= candidate;
        }
      }
      // 当前书被筛选排除时从第一本开始，已在末尾时继续找下一个来源。
      if (result.last || result.content.isEmpty) return random == null && found ? null : pick;
    }
  }

  Future<Book?> _collectionNext(List<BookGroup> collections) async {
    final candidates = <String>{};
    for (final group in collections) {
      final start = _random ? 0 : group.ids.indexOf(book.seriesId) + 1;
      candidates.addAll(group.ids.skip(start));
    }
    candidates.remove(book.seriesId);
    final ids = candidates.toList();
    if (_random) ids.shuffle();
    for (final id in ids) {
      for (var page = 0; ; page++) {
        final books = await _repo.getBooksBySeriesId(seriesId: id, page: page, size: 30);
        final first = books.content.where(_matches).firstOrNull;
        if (first != null) return first;
        if (books.last || books.content.isEmpty) break;
      }
    }
    return null;
  }

  Future<void> show(BuildContext context) async {
    if (_busy || !_jump) return;
    final route = ModalRoute.of(context);
    if (!MobileReading.canContinue(route)) return;
    _busy = true;
    try {
      // 末卷按实际卷序判断，与随机跳转和来源优先级无关。
      late final nextVolume = _repo.getAdjacentBook(book.id, forward: true);
      Future<Book?> nextInOrder({String? listId}) async {
        var next = listId == null
            ? await nextVolume
            : await _repo.getAdjacentBook(book.id, forward: true, readListId: listId);
        while (next != null && !_matches(next)) {
          next = await _repo.getAdjacentBook(next.id, forward: true, readListId: listId);
        }
        return next;
      }

      final groups = <GroupKind, List<BookGroup>>{};
      Future<List<BookGroup>> memberships(GroupKind kind) async => groups[kind] ??= kind == GroupKind.collection
          ? (await _repo.getSeriesCollections(book.seriesId)).map(BookGroup.collection).toList()
          : (await _repo.getBookReadLists(book.id)).map(BookGroup.readList).toList();

      if (!_confirm && !incognito) {
        final missing = <GroupKind>{
          if (_option('askCollection') &&
              (!book.hasSeries || await nextVolume == null) &&
              (await memberships(GroupKind.collection)).isEmpty)
            GroupKind.collection,
          if (_option('askReadList') && (await memberships(GroupKind.readList)).isEmpty) GroupKind.readList,
        };
        if (!context.mounted || !MobileReading.canContinue(route)) return;
        if (missing.isNotEmpty) {
          final proceed = await showReaderEndDialog(context, book, missing: missing, onAdded: groups.remove);
          if (!context.mounted || !MobileReading.canContinue(route) || proceed != true) return;
        }
      }

      Future<({NextBookSource source, Book book, BookGroup? list})?> findNext() async {
        for (final source in _priority.where(_enabled)) {
          Book? next;
          BookGroup? matchedList;
          switch (source) {
            case NextBookSource.series:
              if (!book.hasSeries) continue;
              next = _random
                  ? await _pick((page) => _repo.getBooksBySeriesId(seriesId: book.seriesId, page: page, size: 500))
                  : await nextInOrder();
            case NextBookSource.collection:
              next = await _collectionNext(await memberships(GroupKind.collection));
            case NextBookSource.readList:
              final lists = await memberships(GroupKind.readList);
              if (_random) lists.shuffle();
              for (final list in lists) {
                next = _random
                    ? await _pick((page) => _repo.getReadListBooks(list.id, page: page, size: 500))
                    : await nextInOrder(listId: list.id);
                if (next != null) {
                  matchedList = list;
                  break;
                }
              }
            case NextBookSource.library:
              next = await _libraryNext();
          }
          if (next != null) return (source: source, book: next, list: matchedList);
        }
        return null;
      }

      final dismiss = ReaderWindow.loading(context, '查找下一本…');
      final result = await findNext().whenComplete(() async {
        if (MobileReading.canContinue(route)) await dismiss();
      });
      if (!context.mounted || !MobileReading.canContinue(route)) return;
      if (_confirm) {
        final choice = await showReaderEndDialog(
          context,
          book,
          next: result?.book,
          source: result?.source,
          random: _random,
          filtered: _filtered,
        );
        if (!context.mounted || !MobileReading.canContinue(route) || choice == null) return;
        if (!choice) return AppRouter.leaveReader(context);
      }
      if (result == null) {
        ReaderWindow.notice('已启用的来源中没有可切换的下一本', type: NotifyType.warning);
        return;
      }
      final next = result.book;
      final list = result.list;
      await BookAgent.instance.openReader(
        context,
        bookId: next.id,
        book: next,
        incognito: incognito,
        continuation: ReaderContinuedEvent(
          book.id,
          next.id,
          readList: list == null ? null : (id: list.id, name: list.name),
        ),
      );
    } catch (error) {
      if (context.mounted && MobileReading.canContinue(route)) ReaderWindow.notice('阅读结束操作失败，请重试', type: NotifyType.error);
    } finally {
      _busy = false;
    }
  }
}
