import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/ui/confirm_action.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/common/file_utils.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/user/cubits/local_book_cubit.dart';
import 'package:komga_reader/common/helper/screen_util.dart';
import 'package:komga_reader/browse/views/book_display_view.dart';
import 'package:komga_reader/browse/views/book_selection.dart';
import 'package:easy_refresh/easy_refresh.dart';

/// @author wuhb
/// @createdOn 2025/12/04
/// 本地图书页面
class LocalBookPage extends StatefulWidget {
  const LocalBookPage({super.key});

  static Widget create() {
    return BlocProvider(create: (_) => LocalBookCubit()..load(), child: const LocalBookPage());
  }

  @override
  State<StatefulWidget> createState() => _LocalBookPageState();
}

class _LocalBookPageState extends State<LocalBookPage> with BookSelectionMixin<LocalBookPage> {
  LocalBookCubit get _cubit => context.read<LocalBookCubit>();

  int get _selectedBytes =>
      _cubit.state.visible.where((item) => selectedIds.contains(item.card.id)).fold(0, (sum, item) => sum + item.bytes);

  Future<void> _deleteSelected() async {
    final ids = selectedIds.toList();
    final cubit = _cubit;
    final confirmed = await confirmAction(
      context,
      title: '删除本地图书',
      message: '将移除 ${ids.length} 本下载副本（${formatBytes(_selectedBytes)}）及对应的离线资料。保留阅读记录、书签和映射原文件。',
      action: '删除',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    SmartDialog.showLoading(msg: '删除中...');
    try {
      await cubit.deleteBooks(ids);
    } catch (_) {
      SmartDialog.showNotify(msg: '删除本地图书失败', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
      if (mounted) exitSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    return Scaffold(
      body: BlocBuilder<LocalBookCubit, LocalBookLoaded>(
        builder: (context, state) {
          final cards = state.cards;
          return Column(
            children: [
              TitleBar(
                titleBuilder: selecting ? selectionTitle : null,
                title: selecting ? '已选 ${selectedIds.length} 本 · ${formatBytes(_selectedBytes)}' : '本地图书',
                actions: [if (selecting || cards.isNotEmpty) selectionToggle()],
              ),
              if (selecting)
                Column(
                  children: [
                    selectionActions(ids: cards.map((card) => card.id), onAction: _deleteSelected),
                    TextButton.icon(
                      onPressed: cards.any((card) => card.progress >= 1)
                          ? () => setState(() {
                              selectedIds
                                ..clear()
                                ..addAll(cards.where((card) => card.progress >= 1).map((card) => card.id));
                            })
                          : null,
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: const Text('选中已读'),
                    ),
                  ],
                )
              else if (state.books.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  child: Column(
                    children: [
                      PanelOptions(
                        value: state.format,
                        labels: const {LocalFormat.all: '全部', LocalFormat.epub: 'EPUB', LocalFormat.manga: '漫画'},
                        onChanged: _cubit.filter,
                      ),
                      Row(
                        children: [
                          Icon(Icons.offline_pin_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '${cards.length} 本 · ${formatBytes(state.totalBytes)}${state.reading > 0 ? ' · 在读 ${state.reading} 本' : ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          GlassMenuButton<LocalSort>(
                            context,
                            position: PopupMenuPosition.under,
                            borderRadius: BorderRadius.circular(12),
                            tooltip: '排序',
                            onSelected: _cubit.sort,
                            items: [
                              for (final sort in LocalSort.values)
                                CheckedPopupMenuItem(value: sort, checked: state.sort == sort, child: Text(sort.label)),
                            ],
                            child: SizedBox(
                              height: 44,
                              child: Row(
                                children: [
                                  const Icon(Icons.sort_rounded, size: 18),
                                  const SizedBox(width: 6),
                                  Text(state.sort.label),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: cards.isEmpty
                    ? CommonEmptyView(hintText: state.books.isEmpty ? '暂无本地图书' : '暂无此格式的下载')
                    : EasyRefresh(
                        onRefresh: _cubit.load,
                        child: BookDisplayView(
                          key: ValueKey((state.format, state.sort)),
                          cards: cards,
                          caption: (i) => formatBytes(state.visible[i].bytes),
                          selectedIds: selectedIds,
                          onSelectionChanged: selecting ? toggleSelected : null,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
