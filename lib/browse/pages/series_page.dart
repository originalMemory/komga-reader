import 'package:komga_reader/common/ui/error_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/extension/extension.dart';
import 'package:komga_reader/browse/views/group_picker.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:komga_reader/browse/views/browse_nested_groups_section_view.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/browse/cubits/series_cubit.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/browse/models/series_info_row_vo.dart';
import 'package:komga_reader/browse/views/detail_header.dart';
import 'package:komga_reader/browse/views/komga_thumb_view.dart';
import 'package:komga_reader/browse/views/komga_info_row.dart';
import 'package:komga_reader/browse/views/book_display_view.dart';
import 'package:komga_reader/browse/views/book_download.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/browse/pages/series_info_row_view.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/browse/views/book_pagination.dart';

/// @author wuhb
/// @createdOn 2025/11/26
/// 系列页面
class SeriesPage extends StatefulWidget {
  final String? heroTag;

  const SeriesPage({super.key, this.heroTag});

  @override
  State<StatefulWidget> createState() => _SeriesPageState();

  static Widget create({required Series series, String? heroTag}) {
    return BlocProvider(
      create: (_) => SeriesCubit(series: series),
      child: SeriesPage(heroTag: heroTag),
    );
  }
}

class _SeriesPageState extends PageState<SeriesPage> {
  SeriesCubit get _cubit => context.read<SeriesCubit>();

  final _focusNode = FocusNode();
  final ValueNotifier<int> _collectionsReloadTick = ValueNotifier<int>(0);

  bool _loadingBooks = true;
  final _booksHeading = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadBooks();
    });
  }

  Future<void> _loadBooks() async {
    if (!_loadingBooks) setState(() => _loadingBooks = true);
    await _cubit.loadBooks(page: 0);
    if (mounted) setState(() => _loadingBooks = false);
  }

  @override
  void dispose() {
    _collectionsReloadTick.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = Scaffold(
      body: BlocBuilder<SeriesCubit, SeriesState>(
        builder: (context, state) => Column(
          children: [
            TitleBar(title: state.series.metadata.title, singleLine: true),
            _buildContent(state).expanded(),
          ],
        ),
      ),
    );

    // 桌面模式下添加 ESC 键支持
    if (isDesktop) {
      return Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
            context.pop();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: content,
      );
    }
    return content;
  }

  Widget _buildContent(SeriesState state) {
    final series = state.series;
    final meta = series.metadata;
    final info = SeriesInfoRowVO.fromSeries(series);
    final books = series.booksMetadata;
    final large = isLargeScreen(MediaQuery.sizeOf(context));
    final summary = meta.summary.isNotEmpty
        ? meta.summary
        : books.summary.isNotEmpty && books.summaryNumber.isNotEmpty
        ? '来自第 ${books.summaryNumber} 卷的简介\n${books.summary}'
        : books.summary;
    final pager = state.totalPages <= 1
        ? null
        : BookPagination(
            page: state.currentPage,
            total: state.totalPages,
            onChanged: (index) async {
              await _cubit.loadBooks(page: index);
              if (!mounted) return;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                final heading = _booksHeading.currentContext;
                if (heading != null) Scrollable.ensureVisible(heading);
              });
            },
          );
    final content = SingleChildScrollView(
      padding: EdgeInsets.only(bottom: detailBottomInset(context, Ornament.series)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailHeader(
            title: meta.title,
            cover: KomgaThumbVo(
              url: GlobalConstant.instance.getSeriesThumbnailUrl(series.id) ?? '',
              showCount: series.showCount,
              isUnread: series.isUnread,
            ),
            heroTag: widget.heroTag ?? 'thumbnail-${series.id}',
            summary: summary,
            info: [
              if (books.authors.isNotEmpty)
                Text(
                  books.authors.map((a) => a.name).toSet().join('、'),
                  style: platformTextStyle(fontSize: 15, color: colorScheme.primary),
                ),
              SeriesInfoRowView(vo: info, onUpdated: _cubit.updateSeries),
              Text(
                '共 ${series.booksCount} 本 · 已读 ${series.booksReadCount}',
                style: platformTextStyle(fontWeight: FontWeight.w600),
              ),
              if (series.booksCount > 0)
                LinearProgressIndicator(
                  value: series.booksReadCount / series.booksCount,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(4),
                ),
              Text(
                '阅读中 ${series.booksInProgressCount} · 未读 ${series.booksUnreadCount}',
                style: platformTextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
              ),
            ],
            details: [
              if (meta.publisher.isNotEmpty) KomgaInfoRow.buildLabelRow('出版商', meta.publisher, colorScheme),
              if (meta.genres.isNotEmpty) KomgaInfoRow.buildTagsRow('风格', meta.genres, colorScheme),
              if (books.tags.isNotEmpty) KomgaInfoRow.buildTagsRow('标签', books.tags, colorScheme),
              if (info.readingInfo.isNotEmpty) KomgaInfoRow.buildLabelRow('阅读信息', info.readingInfo, colorScheme),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: Row(
              key: _booksHeading,
              spacing: 10,
              children: [
                const Expanded(child: BookSectionHeading('图书列表', ornament: Ornament.library)),
                if (state.cards.isNotEmpty)
                  TextButton.icon(
                    style: colorScheme.sectionActionStyle,
                    onPressed: () => SeriesDownloadPanel.show(context, _cubit),
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('批量下载'),
                  ),
              ],
            ),
          ),
          _buildBooksList(state),
          if (!large) ?pager,
          BrowseNestedGroupsSectionView(
            detailKind: GroupKind.collection,
            id: series.id,
            reloadListenable: _collectionsReloadTick,
            onAdd: _openAddToCollection,
          ),
        ],
      ),
    );
    return large && pager != null
        ? Column(
            children: [
              Expanded(child: content),
              pager,
            ],
          )
        : content;
  }

  Future<void> _openAddToCollection() async {
    final need = await GroupPicker.show(context, kind: GroupKind.collection, memberId: _cubit.series.id);
    if (need == true && mounted) {
      _collectionsReloadTick.value = _collectionsReloadTick.value + 1;
    }
  }

  Widget _buildBooksList(SeriesState state) {
    if (_loadingBooks) return const PageLoadingView();
    if (state.loadFailed) return CommonErrorView(onTap: _loadBooks);
    return BookDisplayView(
      cards: state.cards,
      onPopBack: isDesktop ? () => _cubit.loadBooks(page: state.currentPage, clearCache: true) : null,
    );
  }
}
