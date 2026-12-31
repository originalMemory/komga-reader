import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/browse/views/book_display_view.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/browse/cubits/library_content_cubit.dart';
import 'package:komga_reader/browse/cubits/library_cubit.dart';
import 'package:komga_reader/browse/views/library_filter_drawer.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/extension/extension.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/browse/views/book_pagination.dart';

/// @author wuhb
/// @createdOn 2025/11/27
class LibraryContentPage extends StatefulWidget {
  const LibraryContentPage({super.key});

  @override
  State<StatefulWidget> createState() => _LibraryContentPageState();
}

class _LibraryContentPageState extends CommonPageState<LibraryContentPage, LibraryContentCubit> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    final maxScroll = position.maxScrollExtent;
    final currentScroll = position.pixels;

    // 当距离底部还有阈值距离时自动加载
    if (maxScroll > 0 && maxScroll - currentScroll < GlobalConstant.scrollLoadMoreThreshold) {
      cubit.loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget buildContent(BuildContext context, BaseState state) {
    if (state is! LibraryContentLoaded) {
      return const SizedBox.shrink();
    }
    final colorScheme = Theme.of(context).colorScheme;
    final vo = state.vo;
    final page = vo.paginationData;

    return Column(
      children: [
        // 总数和筛选按钮行
        Row(
          children: [
            UiMotion.swap(
              context,
              page.totalElements,
              Text(
                '共 ${page.totalElements} 个',
                style: platformTextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
              ),
            ).paddingSymmetric(horizontal: 18, vertical: 4),
            const Spacer(),
            if (cubit.statusTypes != null) ...[
              TextButton.icon(
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(vo.filterVo.changed() ? '已筛选' : '筛选'),
                onPressed: () {
                  ReaderPanel.show(
                    context,
                    alignment: Alignment.centerRight,
                    builder: (_) {
                      return LibraryFilterDrawer(
                        filterVo: vo.filterVo,
                        usesGenres: cubit.usesGenres,
                        loadAuthors: cubit.loadAuthors,
                        statusTypes: cubit.statusTypes!,
                        onFilterChanged: cubit.updateFilter,
                      );
                    },
                  );
                },
              ),
            ],
            if (isDesktop) ...[
              IconButton(
                tooltip: '刷新当前页',
                onPressed: state.loading ? null : () => cubit.loadData(page: page.currentPage, clearCache: true),
                icon: const Icon(Icons.refresh_rounded),
              ),
              const SizedBox(width: 18),
            ],
          ],
        ).sizedBox(height: isDesktop ? 48 : 40),
        if (isDesktop) SizedBox(height: 2, child: state.loading ? const LinearProgressIndicator() : null),
        _buildBooks(vo).expanded(),
      ],
    );
  }

  Widget _buildBooks(LibrarySubVo vo) {
    final page = vo.paginationData;
    final books =
        page.groups.isNotEmpty
            ? _buildGroups(page.groups)
            : BookDisplayView(
              cards: page.cards,
              controller: isDesktop ? null : _scrollController,
            );
    if (isDesktop) {
      return Column(
        children: [
          Expanded(child: KeyedSubtree(key: ValueKey((page.currentPage, cubit.pageSize)), child: books)),
          if (page.totalPages > 1 || cubit.pageSize > 20)
            BookPagination(
              page: page.currentPage,
              total: page.totalPages < 1 ? 1 : page.totalPages,
              pageSize: cubit.pageSize,
              onSizeChanged: (size) => cubit.loadData(page: page.currentPage * cubit.pageSize ~/ size, size: size),
              onChanged: (index) => cubit.loadData(page: index),
            ),
        ],
      );
    }
    return EasyRefresh(
      onRefresh: () => cubit.loadData(page: 0, clearCache: true),
      // 切换筛选也会重置分页，是否可上拉只看当前结果。
      canLoadAfterNoMore: true,
      onLoad: page.currentPage + 1 < page.totalPages ? cubit.loadMore : null,
      child: books,
    );
  }

  Widget _buildGroups(List<BookGroup> groups) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView.separated(
          controller: isDesktop ? null : _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          itemCount: groups.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final group = groups[index];
            return GroupTile(
              group: group,
              trailing: Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
              onTap: () async {
                await group.open(context);
                if (mounted) cubit.loadData(page: 0, clearCache: true);
              },
            );
          },
        ),
      ),
    );
  }
}
