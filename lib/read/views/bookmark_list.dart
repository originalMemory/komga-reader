import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/read/views/manga_thumbnail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/confirm_action.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/db/read_bookmark_dao.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:komga_reader/read/views/bookmark_ribbon.dart';

class BookmarkList extends StatefulWidget {
  final List<ReadBookmark> items;
  final ValueChanged<ReadBookmark> onSelected;
  final String Function(int)? chapterTitle;
  final MangaReaderLoaded? comic;

  const BookmarkList.epub({
    super.key,
    required this.items,
    required this.onSelected,
    required String Function(int) this.chapterTitle,
  }) : comic = null;

  BookmarkList.manga({
    super.key,
    required MangaReaderLoaded state,
    required this.onSelected,
  }) : items = state.bookmarks,
       comic = state,
       chapterTitle = null;

  // 章标题单独占一行，删除本章首条书签时标题留在原位。
  List<Object> get _rows => comic != null
      ? items
      : [
          for (var i = 0; i < items.length; i++) ...[
            if (i == 0 || items[i - 1].position != items[i].position) items[i].position,
            items[i],
          ],
        ];

  @override
  State<BookmarkList> createState() => _BookmarkListState();
}

class _BookmarkListState extends State<BookmarkList> {
  late List<Object> _rows = widget._rows;
  var _list = GlobalKey<AnimatedListState>();
  var _grid = GlobalKey<AnimatedGridState>();

  @override
  void didUpdateWidget(BookmarkList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.items, widget.items)) return;
    final before = _rows;
    final after = widget._rows;
    _rows = after;
    final delta = after.length - before.length;
    if (delta == 0) return;
    // 单条书签可能连同章标题一起变化。批量同步只重建一次。
    Object id(Object row) => row is ReadBookmark ? row.uuid : row;
    var i = 0;
    while (i < before.length && i < after.length && id(before[i]) == id(after[i])) {
      i++;
    }
    final shorter = delta > 0 ? before : after;
    final longer = delta > 0 ? after : before;
    var end = shorter.length;
    while (end > i && id(shorter[end - 1]) == id(longer[end - 1 + delta.abs()])) {
      end--;
    }
    if (end != i || (widget.items.length - oldWidget.items.length).abs() != 1 || delta.abs() > 2) {
      _list = GlobalKey<AnimatedListState>();
      _grid = GlobalKey<AnimatedGridState>();
    } else if (delta > 0) {
      final duration = UiMotion.of(context, UiMotion.enter);
      _list.currentState?.insertAllItems(i, delta, duration: duration);
      _grid.currentState?.insertItem(i, duration: duration);
    } else {
      final duration = UiMotion.of(context, UiMotion.quick);
      for (var offset = delta.abs() - 1; offset >= 0; offset--) {
        final j = i + offset;
        final row = before[j];
        Widget removed(BuildContext context, Animation<double> animation) =>
            IgnorePointer(child: _row(context, row, animation));
        _list.currentState?.removeItem(j, removed, duration: duration);
        _grid.currentState?.removeItem(j, removed, duration: duration);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.fromLTRB(16, 8, 16, 24);
    Widget item(BuildContext context, int i, Animation<double> animation) =>
        IgnorePointer(ignoring: false, child: _row(context, _rows[i], animation));

    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.comic == null)
          AnimatedList(key: _list, padding: padding, initialItemCount: _rows.length, itemBuilder: item)
        else
          AnimatedGrid(
            key: _grid,
            padding: padding,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 16,
              childAspectRatio: .62,
            ),
            initialItemCount: _rows.length,
            itemBuilder: item,
          ),
        AnimatedSwitcher(
          duration: UiMotion.of(context, UiMotion.quick),
          child: _rows.isEmpty ? _EmptyBookmarks(widget.comic != null) : null,
        ),
      ],
    );
  }

  Widget _row(BuildContext context, Object row, Animation<double> animation) {
    final manga = widget.comic;
    final motion = animation.drive(CurveTween(curve: Curves.easeOut));
    final Widget child;
    if (row is int) {
      child = _heading(context, row);
    } else {
      final mark = row as ReadBookmark;
      final card = manga == null ? _excerpt(context, mark) : _thumbnail(context, mark, manga);
      final entry = _entry(context, mark, card);
      child = manga == null ? Padding(padding: const EdgeInsets.only(bottom: 10), child: entry) : entry;
    }
    // 先让出高度再显字，收起时先淡出，避免文字在裁切边缘停留。
    return FadeTransition(
      opacity: manga == null ? animation.drive(CurveTween(curve: const Interval(.45, 1))) : motion,
      child: manga == null
          ? SizeTransition(sizeFactor: motion, alignment: Alignment.topCenter, child: child)
          : ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(motion), child: child),
    );
  }

  Widget _heading(BuildContext context, int chapter) {
    final colors = Theme.of(context).colorScheme;
    final title = widget.chapterTitle!(chapter);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Row(
        children: [
          Flexible(
            child: Text(
              title.isNotEmpty ? title : '第 ${chapter + 1} 章',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: colors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Divider(color: colors.primary.withValues(alpha: .2))),
          const ThemeMark(Ornament.bookmark, size: Size(78, 20)),
        ],
      ),
    );
  }

  Widget _entry(BuildContext context, ReadBookmark mark, Widget child) {
    final colors = Theme.of(context).colorScheme;
    void open() {
      ReaderPanel.dismiss(context);
      widget.onSelected(mark);
    }

    final label = mark.kind == 'highlight' ? '划线' : '书签';
    Future<bool> remove() async {
      final confirmed = await confirmAction(
        context,
        title: '删除$label',
        message: '确定要删除这条$label吗？',
        action: '删除',
        destructive: true,
      );
      return confirmed && await BookAgent.instance.deleteBookmark(mark);
    }

    Future<void> actions(Offset point) async {
      final action = ReaderWindow.contains(context)
          ? await showMenu<String>(
              context: context,
              popUpAnimationStyle: UiMotion.dialog(context),
              position: RelativeRect.fromRect(point & Size.zero, Offset.zero & MediaQuery.sizeOf(context)),
              items: [
                PopupMenuItem(value: 'open', child: Text(widget.comic == null ? '跳转到原文' : '跳转到第 ${mark.position + 1} 页')),
                PopupMenuItem(value: 'delete', child: Text('删除$label', style: TextStyle(color: colors.error))),
              ],
            )
          : await SmartDialog.showAttach<String>(
              animationTime: UiMotion.of(context, UiMotion.standard),
              targetContext: null,
              targetBuilder: (_, _) => point,
              alignment: point.dy > MediaQuery.sizeOf(context).height / 2 ? Alignment.topCenter : Alignment.bottomCenter,
              maskColor: Colors.transparent,
              builder: (_) => withPanelEscape(
                SizedBox(
                  width: 210,
                  child: GlassSurface(
                    tone: GlassTone.overlay,
                    radius: 16,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.menu_book_rounded),
                          title: Text(widget.comic == null ? '跳转到原文' : '跳转到第 ${mark.position + 1} 页'),
                          onTap: () => SmartDialog.dismiss(status: SmartStatus.attach, result: 'open'),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(Icons.delete_outline_rounded, color: colors.error),
                          title: Text('删除$label', style: TextStyle(color: colors.error)),
                          onTap: () => SmartDialog.dismiss(status: SmartStatus.attach, result: 'delete'),
                        ),
                      ],
                    ),
                  ),
                ),
                status: SmartStatus.attach,
              ),
            );
      if (!context.mounted) return;
      if (action == 'open') open();
      if (action == 'delete') await remove();
    }

    return Dismissible(
      key: ValueKey(mark.uuid),
      direction: DismissDirection.endToStart,
      movementDuration: UiMotion.of(context, UiMotion.standard),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: colors.error, borderRadius: BorderRadius.circular(16)),
        child: Icon(Icons.delete_outline_rounded, color: colors.onError),
      ),
      // 成功后由数据库订阅移除条目，失败时由 Dismissible 回弹。
      resizeDuration: null,
      confirmDismiss: (_) => remove(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open,
        onLongPressStart: (details) => actions(details.globalPosition),
        onSecondaryTapUp: (details) => actions(details.globalPosition),
        child: child,
      ),
    );
  }

  String _date(DateTime date) {
    final now = DateTime.now();
    if (DateUtils.isSameDay(now, date)) return '今天';
    if (DateUtils.isSameDay(DateUtils.addDaysToDate(now, -1), date)) return '昨天';
    return '${date.year == now.year ? '' : '${date.year}年'}${date.month}月${date.day}日';
  }

  Widget _excerpt(BuildContext context, ReadBookmark mark) {
    final colors = Theme.of(context).colorScheme;
    final quote = mark.kind == 'highlight';
    final ink = quote ? colors.onTertiaryContainer : colors.primary;
    final time = mark.createdAt;
    final clock = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: quote ? colors.tertiaryContainer.withValues(alpha: .52) : colors.cardFill,
        border: Border.all(color: quote ? colors.tertiary.withValues(alpha: .24) : colors.cardEdge, width: .8),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: cardAccent(context, Ornament.forItem(mark.uuid))))),
          if (quote)
            Positioned(
              left: 0,
              top: 16,
              bottom: 16,
              child: Container(
                width: 3,
                decoration: BoxDecoration(color: colors.tertiary, borderRadius: BorderRadius.circular(2)),
              ),
            ),
          Positioned(
            right: 15,
            top: 0,
            child:
                quote
                    ? Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Icon(Icons.format_quote_rounded, size: 30, color: ink.withValues(alpha: .46)),
                    )
                    : const BookmarkRibbon(width: 17, height: 29, animate: false),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 46, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mark.content.replaceAll('\uFFFC', '〔插图〕'),
                  maxLines: quote ? 5 : 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, height: 1.55, color: colors.onSurface),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(mark.location == null ? '约在本章' : quote ? '划线' : '书签', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: ink)),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        '${_date(time)}  $clock',
                        style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumbnail(BuildContext context, ReadBookmark mark, MangaReaderLoaded manga) {
    final colors = Theme.of(context).colorScheme;
    final current = manga.showsPage(mark.position);
    return Column(
      children: [
        Expanded(child: MangaThumbnail(state: manga, page: mark.position, marked: true)),
        const SizedBox(height: 7),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '第 ${mark.position + 1} 页',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: current ? colors.primary : colors.onSurface,
              ),
            ),
            Flexible(
              child: Text(
                _date(mark.createdAt),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyBookmarks extends StatelessWidget {
  final bool comic;
  const _EmptyBookmarks(this.comic);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (BookTheme.of(context) == BookTheme.lantern)
            const Flexible(child: ThemeMark(Ornament.empty, size: Size(256, 108)))
          else
            SizedBox(
              width: 224,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 6,
                    child: const ThemeMark(Ornament.empty, size: Size(224, 56)),
                  ),
                  Positioned(top: 34, child: CustomPaint(size: const Size(106, 65), painter: _OpenBook(colors))),
                  const Positioned(top: 42, right: 82, child: BookmarkRibbon(width: 13, height: 35)),
                ],
              ),
            ),
          const Text('还没有书签', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            comic ? '在阅读菜单中点「添加」，收藏当前页' : '点右上角收藏本页，或长按正文划线',
            style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _OpenBook extends CustomPainter {
  final ColorScheme colors;
  const _OpenBook(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, 0);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(side, 1);
      final page =
          Path()
            ..moveTo(0, 12)
            ..quadraticBezierTo(19, -3, 48, 6)
            ..lineTo(52, 54)
            ..quadraticBezierTo(19, 46, 0, 60)
            ..close();
      canvas.drawPath(page.shift(const Offset(1, 4)), Paint()..color = colors.primary);
      canvas.drawPath(page, Paint()..color = colors.surfaceContainerLow);
      final pen =
          Paint()
            ..color = colors.primary
            ..strokeWidth = 1.4
            ..style = PaintingStyle.stroke;
      canvas.drawPath(page, pen);
      pen.color = colors.primary.withValues(alpha: .3);
      for (final y in [22.0, 29.0, 36.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(8, y)
            ..quadraticBezierTo(20, y - 8, 40, y - 5),
          pen,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_OpenBook old) => colors != old.colors;
}
