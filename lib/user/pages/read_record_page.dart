import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/user/views/record_cover.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/user/cubits/read_record_cubit.dart';
import 'package:komga_reader/common/model/reading_days.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/extension/widget_extension.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:implicitly_animated_reorderable_list_2/implicitly_animated_reorderable_list_2.dart';
import 'package:implicitly_animated_reorderable_list_2/transitions.dart';

class ReadRecordPage extends StatefulWidget {
  const ReadRecordPage({super.key});

  static Widget create() {
    return BlocProvider(create: (_) => ReadRecordCubit(), child: ReadRecordPage());
  }

  @override
  State<StatefulWidget> createState() => _ReadRecordPageState();
}

class _ReadRecordPageState extends CommonPageState<ReadRecordPage, ReadRecordCubit> {
  final ScrollController _scrollController = ScrollController();

  @override
  bool get useSafeArea => false;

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
  Widget? buildNavigation(BaseState state) => TitleBar(title: '阅读记录');

  Future<void> _openReader(String bookId) async {
    await BookAgent.instance.openReader(context, bookId: bookId, incognito: false);
  }

  @override
  Widget buildContent(BuildContext context, BaseState state) {
    if (state is! ReadRecordLoaded) {
      return SizedBox.shrink();
    }

    if (state.records.isEmpty) return const CommonEmptyView(hintText: '暂无阅读记录');
    final list = EasyRefresh(
      onRefresh: cubit.load,
      onLoad: state.hasMore ? cubit.loadMore : null,
      child: ImplicitlyAnimatedList<ReadRecordItem>(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        items: state.records,
        insertDuration: UiMotion.of(context, UiMotion.enter),
        removeDuration: UiMotion.of(context, UiMotion.quick),
        updateDuration: UiMotion.of(context, UiMotion.quick),
        itemBuilder: (context, animation, item, _) {
          final day = DateUtils.dateOnly(item.startAt);
          final child = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.firstOfDay)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 12),
                  child: BookSectionHeading(
                    DateUtils.isSameDay(day, DateTime.now()) ? '今天' : '${day.year}年${day.month}月${day.day}日',
                    ornament: Ornament.calendar,
                  ),
                ),
              _buildRecordItem(item),
            ],
          );
          return SizeFadeTransition(sizeFraction: 0.7, animation: animation, curve: Curves.easeInOut, child: child);
        },
        areItemsTheSame: (a, b) => a.id == b.id,
      ),
    );
    return BackdropGroup(child: list).paddingOnly(top: TitleBar.totalHeight);
  }

  Widget _buildRecordItem(ReadRecordItem item) {
    final heroTag = 'reading-session-${item.id}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassSurface(
        ornament: Ornament.forItem(item.id.toString()),
        child: InkWell(
          onTap: () => RecordCover.openBook(context, item.bookId, heroTag),
          onLongPress: () => _openReader(item.bookId),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                RecordCover(item.bookId, heroTag: heroTag).sizedBox(width: 58, height: 82),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              [
                                item.time,
                                if (item.sessions > 1) '${item.sessions} 次',
                                if (item.readCount > 0) '${item.readCount} ${item.countType.unit}',
                              ].join(' · '),
                              style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.schedule_rounded, size: 14, color: colorScheme.primary),
                                const SizedBox(width: 4),
                                Text(
                                  readingDuration(item.durationSeconds),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.positions,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
