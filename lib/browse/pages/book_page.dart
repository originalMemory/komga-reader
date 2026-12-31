import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/extension/extension.dart';
import 'package:komga_reader/common/helper/screen_util.dart';
import 'package:komga_reader/common/global_constant.dart' show GlobalConstant;
import 'package:komga_reader/common/router/app_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/common/ui/reader_mode_selector.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/browse/cubits/book_cubit.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/browse/views/detail_header.dart';
import 'package:komga_reader/browse/views/komga_thumb_view.dart';
import 'package:komga_reader/browse/views/komga_icon_button.dart';
import 'package:komga_reader/browse/views/komga_info_row.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/browse/views/book_download.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/ui/confirm_action.dart';
import 'package:komga_reader/browse/pages/series_info_row_view.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/browse/models/book_page_vo.dart';
import 'package:komga_reader/browse/views/group_picker.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:komga_reader/browse/views/browse_nested_groups_section_view.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/models/reading_progress.dart';
import 'package:komga_reader/read/pages/epub_left_drawer.dart';
import 'package:komga_reader/user/pages/book_history_page.dart';

class BookPage extends StatefulWidget {
  final String? heroTag;
  final Map<String, String> coverTags;
  const BookPage({super.key, this.heroTag, this.coverTags = const {}});

  @override
  State<StatefulWidget> createState() => _BookPageState();

  static Widget create({
    required Book? book,
    Series? series,
    String? heroTag,
    String? readListId,
    Map<String, String> coverTags = const {},
  }) {
    return BlocProvider(
      create: (_) => BookCubit(book: book, series: series, readListId: readListId),
      child: BookPage(heroTag: heroTag, coverTags: coverTags),
    );
  }
}

class _BookPageState extends PageState<BookPage> with SingleTickerProviderStateMixin {
  BookCubit get _cubit => context.read<BookCubit>();

  final ValueNotifier<int> _collectionsReloadTick = ValueNotifier<int>(0);
  final ValueNotifier<int> _readListsReloadTick = ValueNotifier<int>(0);

  late bool _loadingDetails;
  late final _turn = AnimationController(vsync: this, lowerBound: -1, upperBound: 1, value: 0);
  int _direction = 0;
  double? _dragStart;

  // 切书后优先返回同一分区内的对应封面，否则回到点进来时的卡片。
  String? _heroTag(BookPageVO vo) => widget.coverTags[vo.id] ?? widget.heroTag;

  @override
  void initState() {
    super.initState();
    _loadingDetails = _cubit.book == null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadDetails();
    });
  }

  Future<void> _loadDetails() async {
    await _cubit.load();
    if (mounted && _loadingDetails) setState(() => _loadingDetails = false);
  }

  void _retryBook() {
    setState(() => _loadingDetails = true);
    _loadDetails();
  }

  @override
  void dispose() {
    _turn.dispose();
    _readListsReloadTick.dispose();
    _collectionsReloadTick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<BookCubit, BookState>(
        listenWhen: (old, next) =>
            next is BookNeedUpdateId ||
            next is BookLoaded &&
                (old is! BookLoaded || old.previousBook != next.previousBook || old.nextBook != next.nextBook),
        listener: (context, state) {
          if (state is BookNeedUpdateId) {
            _showBookIdUpdateDialog(state);
          } else if (state is BookLoaded) {
            for (final neighbor in [state.previousBook, state.nextBook].nonNulls) {
              KomgaThumbView.preload(context, neighbor.getThumbnailUrl(GlobalConstant.instance.baseUrl));
            }
          }
        },
        buildWhen: (_, cur) => cur is BookLoaded,
        builder: (context, state) {
          if (state is! BookLoaded) return const SizedBox.shrink();
          final prev = state.previousBook, next = state.nextBook;
          final target = switch (_direction) {
            1 => next,
            -1 => prev,
            _ => null,
          };
          final motion = BookMotion(_turn, 0);
          final adjacent = BookMotion(_turn, _direction);
          final preview = target == null
              ? null
              : BookLoaded(
                  vo: BookPageVO.fromBookAndSeries(target, target.seriesId == _cubit.series?.id ? _cubit.series : null),
                  readListContextName: state.readListContextName,
                );
          final content = Column(
            children: [
              TitleBar(
                title: state.vo.title.isEmpty ? '图书详情' : state.vo.title,
                singleLine: true,
                titleBuilder: (text) => ClipRect(
                  child: Stack(
                    children: [
                      Center(child: motion.slide(text, title: true)),
                      if (preview != null)
                        Center(
                          child: adjacent.slide(
                            Text(preview.vo.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.style),
                            title: true,
                          ),
                        ),
                    ],
                  ),
                ),
                actions: prev == null && next == null ? null : [_arrow(-1, prev), _arrow(1, next)],
              ),
              Expanded(
                child: IgnorePointer(
                  ignoring: target != null,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildContent(state, motion, _cubit.book),
                      if (preview != null)
                        ExcludeFocus(child: ExcludeSemantics(child: _buildContent(preview, adjacent, target))),
                    ],
                  ),
                ),
              ),
            ],
          );
          return Focus(
            autofocus: isDesktop,
            onKeyEvent: (_, event) {
              if (!isDesktop || event is! KeyDownEvent || SmartDialog.checkExist()) return KeyEventResult.ignored;
              if (event.logicalKey == LogicalKeyboardKey.escape) {
                context.pop();
              } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft && prev != null) {
                _go(-1, prev);
              } else if (event.logicalKey == LogicalKeyboardKey.arrowRight && next != null) {
                _go(1, next);
              } else {
                return KeyEventResult.ignored;
              }
              return KeyEventResult.handled;
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onHorizontalDragStart: (d) {
                if (_turn.isAnimating) return;
                final x = d.localPosition.dx;
                if (!isDesktop && (x < 24 || x < MediaQuery.systemGestureInsetsOf(context).left)) return;
                _dragStart = x;
              },
              onHorizontalDragUpdate: (d) {
                final start = _dragStart;
                if (start == null) return;
                final x = (start - d.localPosition.dx) / context.size!.width;
                final value = x.clamp(prev == null ? 0.0 : -1.0, next == null ? 0.0 : 1.0);
                if (_direction != value.sign) setState(() => _direction = value.sign.toInt());
                _turn.value = value;
              },
              onHorizontalDragEnd: (d) {
                if (_dragStart == null) return;
                _dragStart = null;
                final speed = -(d.primaryVelocity ?? 0) * _direction;
                final commit = speed.abs() > 450 ? speed > 0 : _turn.value.abs() > .30;
                _settle(commit ? (_direction > 0 ? next : prev) : null);
              },
              onHorizontalDragCancel: () {
                if (_dragStart != null) _settle(null);
                _dragStart = null;
              },
              child: content,
            ),
          );
        },
      ),
    );
  }

  Widget _arrow(int direction, Book? target) => IconButton(
    tooltip: direction > 0 ? '下一本' : '上一本',
    visualDensity: VisualDensity.compact,
    icon: Icon(direction > 0 ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, size: 22),
    onPressed: target == null ? null : () => _go(direction, target),
  );

  void _go(int direction, Book book) {
    if (_dragStart != null || _direction != 0) return;
    setState(() => _direction = direction);
    _settle(book);
  }

  Future<void> _settle(Book? target) async {
    final direction = _direction;
    if (direction == 0) return;
    final end = target == null ? 0.0 : direction.toDouble();
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: (260 * (end - _turn.value).abs()).round());
    await _turn.animateTo(end, duration: duration, curve: Curves.easeOutCubic);
    if (!mounted) return;
    if (target != null) _cubit.switchBook(target, forward: direction > 0);
    _turn.value = 0;
    setState(() => _direction = 0);
  }

  String formatDateTimeWithTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${local.toDateString()} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  Widget _readStatus(ReadProgress? read) {
    final label = switch (read?.completed) {
      null => '未读',
      true => '已读',
      false => '阅读中',
    };
    return GlassMenuButton<bool>(
      context,
      tooltip: '更改阅读状态',
      position: PopupMenuPosition.under,
      borderRadius: BorderRadius.circular(8),
      onSelected: (done) => done ? _cubit.markAsRead() : _cubit.markAsUnread(),
      items: [
        for (final (done, icon, text) in [
          if (read?.completed != true) (true, Icons.done_all_rounded, '标为已读'),
          if (read != null) (false, Icons.restart_alt_rounded, '标为未读'),
        ])
          PopupMenuItem(
            value: done,
            child: Row(
              spacing: 10,
              children: [
                Icon(icon, color: colorScheme.primary, size: 18),
                Text(text, style: platformTextStyle(fontSize: 14, color: colorScheme.onSurface)),
              ],
            ),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: colorScheme.primary.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: platformTextStyle(fontSize: 12, color: colorScheme.primary, fontWeight: FontWeight.w500),
            ),
            Icon(Icons.expand_more_rounded, size: 15, color: colorScheme.primary),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BookLoaded state, BookMotion motion, Book? book) {
    final vo = state.vo;
    final phone = !isLargeScreen(MediaQuery.sizeOf(context));
    final manifest = state.manifest;
    final record = state.readRecord;
    final lastChapter = record == null ? null : EpubReaderIndex.fromStored(record.endPosition).chapter;
    final read = vo.readProgress;
    final manga = vo.mediaType.isPaged ? mangaPosition(record, read, vo.pagesCount) : null;
    final page = manga == null ? read?.page : manga.index + 1;
    final readDate = manga?.date ?? read?.readDate;
    final progress = switch (page) {
      null => null,
      _ when manga == null && read?.completed == true => 1.0,
      _ when manga != null => manga.progress,
      _ when vo.pagesCount > 0 => (page / vo.pagesCount).clamp(0.0, 1.0),
      _ => null,
    };
    final position = manifest == null ? null : record?.endPositionName;
    final separateChapter = phone && position != null && position.isNotEmpty;
    final epub = vo.mediaType == BookMediaType.epubZip;
    final reading = page != null && read?.completed != true;
    final metadata = Text(
      [
        if (!vo.oneshot && vo.number.isNotEmpty) '第 ${vo.number} 卷',
        if (manifest != null) '${manifest.readingOrder.length} 章' else '${vo.pagesCount} 页',
        vo.mediaType.name(compact: phone && !vo.oneshot),
      ].join(' · '),
      style: platformTextStyle(fontSize: phone ? 13 : 14, color: colorScheme.onSurfaceVariant),
    );

    return SingleChildScrollView(
      key: ValueKey(vo.id),
      primary: false,
      padding: EdgeInsets.only(bottom: ScreenUtil.bottomPadding + detailBottomInset(context, Ornament.detail)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailHeader(
            title: vo.title,
            cover: KomgaThumbVo(url: vo.getThumbnailUrl(), bookId: vo.id.isEmpty ? null : vo.id, isUnread: read == null),
            heroTag: motion.preview ? null : _heroTag(vo),
            motion: motion,
            loadingCover: motion.preview
                ? KomgaThumbVo(url: _cubit.book!.getThumbnailUrl(GlobalConstant.instance.baseUrl))
                : null,
            summary: vo.summary,
            details: _buildDetailInfo(state),
            actions: (wide) => _readingControls(state, book, wide: wide, phone: phone, lastChapter: lastChapter),
            info: [
              if (vo.authors.isNotEmpty)
                Text(
                  vo.authors.map((a) => a.name).toSet().join('、'),
                  style: platformTextStyle(fontSize: 15, color: colorScheme.primary),
                ),
              if (vo.oneshot && vo.seriesInfo != null)
                SeriesInfoRowView(vo: vo.seriesInfo!, onUpdated: _cubit.updateSeries),
              if (!vo.oneshot && vo.seriesTitle.isNotEmpty)
                KomgaIconButton(
                  icon: Icons.collections_bookmark,
                  label: vo.seriesTitle,
                  onPressed: () => _navigateToSeries(vo),
                ),
              if (_cubit.book != null)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    if (phone && page == null)
                      OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        spacing: 6,
                        overflowSpacing: 4,
                        children: [metadata, motion.status(_readStatus(null))],
                      )
                    else
                      metadata,
                    if (state.readListContextName != null)
                      Text(
                        state.readListContextName!,
                        style: platformTextStyle(fontSize: 13, color: colorScheme.secondary),
                      ),
                  ],
                ),
              if (page != null && readDate != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: phone ? 2 : 7,
                  children: [
                    if (separateChapter) Text(position, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (progress != null || phone)
                      Row(
                        children: [
                          if (!separateChapter)
                            Expanded(
                              child: Text(
                                phone ? '$page页' : position ?? '第 $page 页',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: phone ? platformTextStyle(fontSize: 13) : null,
                              ),
                            ),
                          if (progress != null)
                            Text(
                              '${(progress * 100).toStringAsFixed(2)}%',
                              style: platformTextStyle(color: colorScheme.primary, fontWeight: FontWeight.w600),
                            ),
                          if (separateChapter) const Spacer(),
                          if (phone) ...[const SizedBox(width: 5), motion.status(_readStatus(read))],
                        ],
                      ),
                    if (progress != null)
                      LinearProgressIndicator(value: progress, minHeight: 5, borderRadius: BorderRadius.circular(4)),
                    Text(
                      [
                        '上次阅读 ${formatDateTimeWithTime(readDate)}',
                        if (read?.completed == true && !phone)
                          '已读完'
                        else if (reading &&
                            manifest != null &&
                            lastChapter != null &&
                            lastChapter < manifest.readingOrder.length)
                          '剩余 ${manifest.readingOrder.length - lastChapter} 章'
                        else if (reading && !epub && vo.pagesCount > page)
                          '剩余 ${vo.pagesCount - page} 页',
                      ].join(' · '),
                      style: platformTextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
            ],
          ),
          if (!motion.preview && _cubit.book != null)
            motion.slide(BookHistoryCard(key: ValueKey(vo.id), book: _cubit.book!)),
          if (!motion.preview && vo.oneshot && (vo.seriesId ?? '').isNotEmpty)
            motion.slide(
              BrowseNestedGroupsSectionView(
                detailKind: GroupKind.collection,
                id: vo.seriesId!,
                reloadListenable: _collectionsReloadTick,
                onAdd: () => _openAddToCollectionPicker(state),
              ),
            ),
          if (!motion.preview && vo.id.isNotEmpty)
            motion.slide(
              BrowseNestedGroupsSectionView(
                detailKind: GroupKind.readList,
                id: vo.id,
                reloadListenable: _readListsReloadTick,
                onAdd: _openAddToReadListPicker,
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _readingControls(
    BookLoaded state,
    Book? book, {
    required bool wide,
    required bool phone,
    required int? lastChapter,
  }) {
    if (book == null) return [_loadingDetails ? const PageLoadingView() : CommonErrorView(onTap: _retryBook)];
    final vo = state.vo;
    final manifest = state.manifest;
    final read = vo.readProgress;
    const controlsWidth = 292.0;
    final mode = vo.mediaType == BookMediaType.epubZip || vo.mediaType.isManga
        ? SizedBox(
            width: controlsWidth,
            child: ReaderModeSelector(
              manga: vo.mediaType.isManga,
              epubId: vo.mediaType == BookMediaType.epubZip ? vo.id : null,
              expanded: true,
            ),
          )
        : null;
    final buttonStyle = wide ? null : FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12));
    final primary = FilledButton.icon(
      style: jadeButtonStyle(colorScheme, compact: !wide),
      onPressed: () => _openReader(false, state),
      icon: const Icon(Icons.menu_book_rounded, size: 19),
      label: Text(phone && read?.completed == false ? '继续阅读' : '阅读'),
    );
    Widget action(String label, IconData icon, VoidCallback? onPressed) => phone
        ? IconButton.filledTonal(tooltip: label, onPressed: onPressed, icon: Icon(icon, size: 20))
        : FilledButton.tonalIcon(style: buttonStyle, onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label));

    final actions = <Widget>[
      if (phone) Expanded(child: primary) else primary,
      if (manifest != null && manifest.toc.isNotEmpty)
        action('目录', Icons.format_list_bulleted_rounded, () async {
          final href = await EpubLeftDrawer.pickChapter(context, manifest, currentChapter: lastChapter);
          if (mounted && href != null) await _openReader(false, state, chapterHref: href);
        }),
      if (book.canDownload)
        ValueListenableBuilder(
          valueListenable: BookAgent.instance.downloadRevision,
          builder: (_, _, _) => FutureBuilder<DownloadState>(
            key: ValueKey(vo.id),
            future: BookAgent.instance.downloadState(book),
            builder: (_, snapshot) {
              Future<void> download() async {
                await DownloadDialog.show(context, [book]);
                if (mounted && _cubit.book?.id == vo.id) _cubit.loadMetaData();
              }
              return switch (snapshot.data) {
                DownloadState.current => action('已下载', Icons.download_done_rounded, null),
                DownloadState.update => action('更新', Icons.update_rounded, download),
                DownloadState.repair => action('重新下载', Icons.refresh_rounded, download),
                _ => action('下载', Icons.download_rounded, snapshot.hasData ? download : null),
              };
            },
          ),
        ),
      action('无痕阅读', Icons.visibility_off_outlined, () => _openReader(true, state)),
    ];
    return [
      if (!phone)
        Wrap(
          alignment: wide ? WrapAlignment.start : WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            ?mode,
            if (read?.completed != true)
              TextButton.icon(
                onPressed: _cubit.markAsRead,
                icon: const Icon(Icons.done_all_rounded, size: 17),
                label: const Text('标为已读'),
              ),
            if (read != null)
              TextButton.icon(
                onPressed: _cubit.markAsUnread,
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const Text('标为未读'),
              ),
          ],
        ),
      if (phone && mode != null) Center(child: mode),
      if (phone)
        Center(
          child: SizedBox(
            width: controlsWidth,
            child: Row(spacing: 8, children: actions),
          ),
        )
      else
        Wrap(
          alignment: wide ? WrapAlignment.start : WrapAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: actions,
        ),
    ];
  }

  List<Widget> _buildDetailInfo(BookLoaded state) {
    final vo = state.vo;
    return [
      if (vo.seriesPublisher != null && vo.seriesPublisher!.isNotEmpty)
        KomgaInfoRow.buildLabelRow('出版商', vo.seriesPublisher!, colorScheme),
      if (vo.seriesGenres != null && vo.seriesGenres!.isNotEmpty)
        KomgaInfoRow.buildTagsRow('风格', vo.seriesGenres!, colorScheme),
      if (vo.tags.isNotEmpty) KomgaInfoRow.buildTagsRow('标签', vo.tags, colorScheme),
      if (vo.releaseDate != null) KomgaInfoRow.buildLabelRow('发布日期', vo.releaseDate!.toDateString(), colorScheme),
      KomgaInfoRow.buildLabelRow('大小', vo.size, colorScheme),
      if (vo.seriesInfo case final info? when vo.oneshot && info.readingInfo.isNotEmpty)
        KomgaInfoRow.buildLabelRow('阅读信息', info.readingInfo, colorScheme),
      KomgaInfoRow.buildLabelRow('文件来源', vo.url, colorScheme),
      KomgaInfoRow.buildLabelRow('创建时间', formatDateTimeWithTime(vo.created), colorScheme),
      KomgaInfoRow.buildLabelRow('最后修改时间', formatDateTimeWithTime(vo.lastModified), colorScheme),
    ];
  }

  /// 打开阅读器
  Future<void> _openReader(bool incognito, BookLoaded state, {String? chapterHref}) {
    return BookAgent.instance.openReader(
      context,
      bookId: state.vo.id,
      book: _cubit.book,
      incognito: incognito,
      chapterHref: chapterHref,
    );
  }

  /// 跳转到系列页面
  Future<void> _navigateToSeries(BookPageVO vo) async {
    final seriesId = vo.seriesId;
    if (seriesId == null) {
      SmartDialog.showNotify(msg: '获取系列信息失败，请退出重试', notifyType: NotifyType.error);
      return;
    }
    try {
      SmartDialog.showLoading(msg: '正在加载系列');
      final series = await KomgaRepo().getSeries(seriesId);
      if (mounted && _cubit.book?.seriesId == seriesId) {
        context.push(
          Routes.series,
          extra: SeriesPageExtra(series: series, heroTag: _heroTag(vo)),
        );
      }
    } catch (_) {
      SmartDialog.showNotify(msg: '获取系列信息失败', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  /// 显示 bookId 更新确认对话框
  Future<void> _showBookIdUpdateDialog(BookNeedUpdateId state) async {
    final confirmed = await confirmAction(
      context,
      title: '更新图书 ID？',
      message: '有一本同名、同作者的图书使用了不同的 ID。是否将关联记录更新到新 ID？\n\n原 ID  ${state.oldBookId}\n新 ID  ${state.newBookId}',
      action: '更新',
    );
    if (!confirmed || !mounted) return;
    _cubit.updateBookId(oldBookId: state.oldBookId, newBookId: state.newBookId);
  }

  Future<void> _openAddToReadListPicker() async {
    final book = _cubit.book;
    if (book == null) {
      SmartDialog.showNotify(msg: '获取图书信息失败，请退出重试', notifyType: NotifyType.error);
      return;
    }
    final needRefresh = await GroupPicker.show(context, kind: GroupKind.readList, memberId: book.id);
    if (needRefresh == true && mounted) {
      _readListsReloadTick.value = _readListsReloadTick.value + 1;
    }
  }

  Future<void> _openAddToCollectionPicker(BookLoaded state) async {
    final book = _cubit.book;
    final sid = state.vo.seriesId;
    if (book == null || sid == null || sid.isEmpty) return;
    final needRefresh = await GroupPicker.show(context, kind: GroupKind.collection, memberId: sid);
    if (needRefresh == true && mounted) {
      _collectionsReloadTick.value = _collectionsReloadTick.value + 1;
    }
  }
}
