import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/common/db/drift_db.dart' show DriftDB;
import 'package:komga_reader/read/models/reading_progress.dart';
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/browse/views/komga_thumb_view.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/router/app_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/ui/pressable.dart';
import 'package:uuid/uuid.dart';

/// CommonCard 的 VO
class CommonCardVo {
  final String id;
  final String heroTag = 'card-thumbnail-${const Uuid().v4()}';
  final KomgaThumbVo thumbVo;
  final String title;
  final double progress;
  Object _data;
  Object get data => _data;
  final String? readListId; // 阅读列表 ID

  CommonCardVo({
    required this.id,
    required this.thumbVo,
    required this.title,
    this.progress = 0,
    required this._data,
    this.readListId,
  });

  static Future<List<CommonCardVo>> fromBooks(List<Book> books, {String? readListId}) async {
    bool paged(Book book) => book.media.mediaType.isPaged && book.readProgress?.completed != true;
    final ids = [for (final book in books) if (paged(book)) book.id];
    final records = await DriftDB.instance.readRecordDao.latestByBook(bookIds: ids);
    return books.map((book) {
      final position = paged(book) ? mangaPosition(records[book.id], book.readProgress, book.media.pagesCount) : null;
      final progress = book.readProgress != null || position?.offset != null ? position?.progress : null;
      return CommonCardVo.fromBook(book, readListId: readListId, progress: progress);
    }).toList();
  }

  factory CommonCardVo.fromBook(Book book, {String? readListId, double? progress}) {
    return CommonCardVo.fromBookCover(
      book,
      book.getThumbnailUrl(GlobalConstant.instance.baseUrl),
      readListId: readListId,
      progress: progress,
    );
  }

  factory CommonCardVo.fromBookCover(Book book, String coverUrl, {double? progress, String? readListId}) {
    progress ??= switch (book.readProgress) {
      null => null,
      ReadProgress(completed: true) => 1.0,
      final position => book.media.pagesCount > 0 ? position.page / book.media.pagesCount : 0.0,
    };
    return CommonCardVo(
      id: book.id,
      thumbVo: KomgaThumbVo(url: coverUrl, bookId: book.id, isUnread: progress == null),
      title: book.hasSeries ? '${book.metadata.number} · ${book.displayTitle}' : book.displayTitle,
      progress: progress ?? 0,
      data: book,
      readListId: readListId,
    );
  }

  factory CommonCardVo.fromSeries(Series series) {
    return CommonCardVo(
      id: series.id,
      thumbVo: KomgaThumbVo(
        url: GlobalConstant.instance.getSeriesThumbnailUrl(series.id) ?? '',
        showCount: series.showCount,
        isUnread: series.isUnread,
      ),
      title: series.metadata.title,
      data: series,
    );
  }
}

class CommonCard extends StatelessWidget {
  static const _corners = BorderRadius.horizontal(left: Radius.circular(3), right: Radius.circular(7));

  final CommonCardVo vo;
  final VoidCallback? onPopBack;
  final CommonCardVo? download;
  final Map<String, String> Function()? visibleCovers;
  final double width;
  final bool selected;
  final VoidCallback? onSelectionChanged;

  const CommonCard({
    super.key,
    required this.vo,
    this.onPopBack,
    this.download,
    this.visibleCovers,
    required this.width,
    this.selected = false,
    this.onSelectionChanged,
  });

  bool get _canRead => switch (vo.data) {
    Book() => true,
    Series series => isDesktop && (series.oneshot || series.booksCount == 1),
    _ => false,
  };

  static double heightFor(double width) => width * 1.414;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final display = download ?? vo;
    final reading = display.progress > 0 && display.progress < 1;
    final selecting = onSelectionChanged != null;
    final height = heightFor(width);
    void openReader() => _openReader(context);
    final read = !selecting && _canRead ? openReader : null;
    final tap = onSelectionChanged ?? (download == null ? () => _handleNavigation(context) : openReader);
    final card = Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: _corners,
        color: colors.surfaceContainer,
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(1, 3)),
          BoxShadow(color: Color(0x30000000), blurRadius: 2, offset: Offset(0, 1)),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          KomgaThumbView(
            vo: display.thumbVo,
            width: width,
            height: height,
            borderRadius: _corners,
            heroTag: vo.heroTag,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x32000000), Color(0x28FFFFFF), Color(0x26000000), Colors.transparent],
                stops: [0, .025, .045, .09],
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(9, 14, 7, 9),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0x99101018), Color(0xE6101018)],
                  stops: [0, .36, 1],
                ),
              ),
              child: Text(
                vo.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: platformTextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
          ),
          if (reading)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(
                value: display.progress,
                minHeight: 3,
                color: colors.tertiary,
                backgroundColor: Colors.white24,
              ),
            ),
          if (selecting && selected) ColoredBox(color: colors.primary.withValues(alpha: .12)),
          if (selecting)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? colors.primary : colors.scrim.withValues(alpha: .32),
                  border: Border.all(color: colors.primaryFixed.withValues(alpha: .8), width: 1.5),
                ),
                child: AnimatedScale(
                  scale: selected ? 1 : 0,
                  duration: UiMotion.of(context, UiMotion.quick),
                  curve: Curves.easeOutCubic,
                  child: Icon(Icons.check_rounded, size: 18, color: colors.onPrimary),
                ),
              ),
            ),
        ],
      ),
    );
    final interactive = isDesktop
        ? _DesktopCard(onTap: tap, onRead: read, child: card)
        : Pressable(borderRadius: _corners, onTap: tap, onLongPress: read, child: card);
    return selecting ? Semantics(checked: selected, child: interactive) : interactive;
  }

  void _handleNavigation(BuildContext context) async {
    final data = vo.data;
    if (data is Book) {
      await context.push(
        Routes.book,
        extra: BookPageExtra(
          book: data, heroTag: vo.heroTag, readListId: vo.readListId, coverTags: visibleCovers?.call() ?? const {},
        ),
      );
    } else if (data is Series) {
      // 搜索、推荐等页面会复用书卡。只在详情打开期间同步编辑结果，保留原 Hero 标签。
      final changes = EventUtil.listen<SeriesUpdatedEvent>(onData: (event) {
        if (event.series.id == data.id) vo._data = event.series;
      });
      try {
        if (data.oneshot) {
          await context.push(Routes.book, extra: BookPageExtra(series: data, heroTag: vo.heroTag));
        } else {
          await context.push(Routes.series, extra: SeriesPageExtra(series: data, heroTag: vo.heroTag));
        }
      } finally {
        await changes.cancel();
      }
    }
    onPopBack?.call();
  }

  Future<void> _openReader(BuildContext context) async {
    final data = (download ?? vo).data;
    if (!_canRead) return;

    Book? book;
    if (data is Book) {
      book = data;
    } else if (data is Series) {
      try {
        book = (await KomgaRepo().getBooksBySeriesId(seriesId: data.id, size: 1)).content.firstOrNull;
      } catch (_) {
        // 下方统一处理加载失败和空系列。
      }
      if (!context.mounted) return;
    }
    if (book == null) {
      SmartDialog.showNotify(msg: '无法加载图书，请稍后重试', notifyType: NotifyType.error);
      return;
    }
    await BookAgent.instance.openReader(context, bookId: book.id, incognito: false, book: book, offline: download != null);
  }
}

class _DesktopCard extends StatefulWidget {
  final VoidCallback onTap;
  final VoidCallback? onRead;
  final Widget child;

  const _DesktopCard({required this.onTap, this.onRead, required this.child});

  @override
  State<_DesktopCard> createState() => _DesktopCardState();
}

class _DesktopCardState extends State<_DesktopCard> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final active = _hover || _focus;
    return InkWell(
      borderRadius: CommonCard._corners,
      onTap: widget.onTap,
      onLongPress: widget.onRead,
      onHover: (value) => setState(() => _hover = value),
      onFocusChange: (value) => setState(() => _focus = value),
      child: Stack(
        children: [
          widget.child,
          if (active)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                    borderRadius: CommonCard._corners,
                  ),
                ),
              ),
            ),
          if (active && widget.onRead != null)
            Positioned(
              right: 6,
              bottom: 48,
              child: IconButton.filledTonal(
                tooltip: '直接阅读',
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                onPressed: widget.onRead,
              ),
            ),
        ],
      ),
    );
  }
}
