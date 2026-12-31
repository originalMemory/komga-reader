import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/browse/cubits/group_detail_cubit.dart';
import 'package:komga_reader/browse/views/book_pagination.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/browse/views/book_display_view.dart';
import 'package:komga_reader/browse/views/book_selection.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/ui/confirm_action.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';

class GroupContents extends StatefulWidget {
  const GroupContents({super.key});

  static Widget create(GroupKind kind, String id) => BlocProvider(create: (_) => GroupDetailCubit(kind, id), child: const GroupContents());

  @override
  State<GroupContents> createState() => _GroupContentsState();
}

class _GroupContentsState extends CommonPageState<GroupContents, GroupDetailCubit> with BookSelectionMixin<GroupContents> {
  final _scroll = ScrollController();
  bool _loading = false;

  @override
  bool get useSafeArea => false;

  @override
  Widget? buildNavigation(BaseState state) => state is GroupLoaded ? null : TitleBar(title: cubit.kind.label);

  @override
  void initState() {
    super.initState();
    if (!isDesktop) {
      _scroll.addListener(() {
        if (_scroll.position.maxScrollExtent > 0 && _scroll.position.extentAfter < 200) _loadMore();
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<IndicatorResult> _loadMore() {
    final state = cubit.state;
    if (state is! GroupLoaded || !state.hasMore) return Future.value(IndicatorResult.noMore);
    return cubit.changePage(state.page + 1, state.size);
  }

  Future<IndicatorResult> _refresh({int? page, int? size}) async {
    if (_loading) return IndicatorResult.none;
    if (isDesktop) setState(() => _loading = true);
    final result = await (page == null ? cubit.refresh() : cubit.changePage(page, size!));
    if (!mounted) return result;
    if (isDesktop) setState(() => _loading = false);
    if (result != IndicatorResult.fail && result != IndicatorResult.none) {
      if (selecting) exitSelection();
      if (page != null && _scroll.hasClients) _scroll.jumpTo(0);
    }
    return result;
  }

  Future<void> _delete(BookGroup group) async {
    final label = group.kind.label;
    final confirmed = await confirmAction(
      context,
      title: '删除$label',
      message: '确定删除「${group.name}」？此操作不可恢复。',
      action: '删除',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      SmartDialog.showLoading(msg: '删除中…');
      final repo = KomgaRepo();
      if (group.kind == GroupKind.collection) {
        await repo.deleteCollection(group.id);
      } else {
        await repo.deleteReadList(group.id);
      }
      if (!mounted) return;
      context.pop(true);
      SmartDialog.showNotify(msg: '已删除$label', notifyType: NotifyType.success);
    } catch (_) {
      SmartDialog.showNotify(msg: '删除失败', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  Future<void> _rename(BookGroup group) async {
    var draft = group.name;
    final name = await BookDialog.show<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => BookDialog(
          title: '修改${group.kind.label}名称',
          icon: Icons.edit_outlined,
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('取消')),
            FilledButton(
              onPressed: draft.trim().isEmpty ? null : () => Navigator.pop(dialogContext, draft.trim()),
              child: const Text('保存'),
            ),
          ],
          child: TextFormField(
            initialValue: group.name,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: '名称'),
            onChanged: (value) => setDialogState(() => draft = value),
            onFieldSubmitted: (value) {
              if (value.trim().isNotEmpty) Navigator.pop(dialogContext, value.trim());
            },
          ),
        ),
      ),
    );
    if (!mounted || name == null || name == group.name) return;
    await _update(group, name: name);
  }

  Future<void> _removeSelected(BookGroup group) async {
    final ids = selectedIds.toSet();
    final confirmed = await confirmAction(
      context,
      title: '移出${group.kind.label}',
      message:
          '确定从「${group.name}」移出选中的 ${ids.length} ${group.kind == GroupKind.collection ? '个系列' : '本图书'}吗？不会删除图书文件。若移出后分组为空，将同时删除该${group.kind.label}。',
      action: '移出',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _update(group, removed: ids);
  }

  Future<void> _update(BookGroup group, {String? name, Set<String> removed = const {}}) async {
    final repo = KomgaRepo();
    var deleted = false;
    try {
      SmartDialog.showLoading(msg: '保存中…');
      if (group.kind == GroupKind.collection) {
        if (name != null) {
          await repo.patchCollection(collectionId: group.id, name: name);
        } else {
          final current = await repo.getCollection(group.id);
          final ids = current.seriesIds.where((id) => !removed.contains(id)).toList();
          if (ids.isEmpty) {
            await repo.deleteCollection(group.id);
            deleted = true;
          } else {
            await repo.patchCollection(collectionId: group.id, seriesIds: ids);
          }
        }
      } else {
        if (name != null) {
          await repo.patchReadList(readListId: group.id, name: name);
        } else {
          final current = await repo.getReadList(group.id);
          final ids = current.bookIds.where((id) => !removed.contains(id)).toList();
          if (ids.isEmpty) {
            await repo.deleteReadList(group.id);
            deleted = true;
          } else {
            await repo.patchReadList(readListId: group.id, bookIds: ids);
          }
        }
      }
      if (!mounted) return;
      exitSelection();
      if (deleted) {
        context.pop(true);
      } else {
        if (await cubit.refresh() == IndicatorResult.fail) return;
      }
      SmartDialog.showNotify(msg: name == null ? '已移出所选内容' : '名称已修改', notifyType: NotifyType.success);
    } catch (_) {
      SmartDialog.showNotify(msg: '保存失败，请重试', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  Widget _toolbar(GroupLoaded loaded) {
    final group = loaded.group;
    if (selecting) {
      return selectionActions(
        ids: loaded.cards.map((card) => card.id),
        onAction: () => _removeSelected(group),
        actionLabel: '移出',
        actionIcon: Icons.remove_circle_outline_rounded,
        allLabel: isDesktop ? '全选本页' : '全选已加载',
      );
    }
    final date = group.modified.toLocal();
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth >= 600;
        return Row(
          children: [
            Icon(group.kind.icon, color: colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Wrap(
                spacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(group.countLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${date.year}年${date.month}月${date.day}日更新', style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            for (final (label, icon, color, action) in [
              ('修改名称', Icons.edit_outlined, colorScheme.primary, () => _rename(group)),
              ('删除${group.kind.label}', Icons.delete_outline_rounded, colorScheme.error, () => _delete(group)),
            ])
              if (wide)
                TextButton.icon(
                  onPressed: action,
                  style: TextButton.styleFrom(foregroundColor: color),
                  icon: Icon(icon, size: 18),
                  label: Text(label),
                )
              else
                IconButton(
                  tooltip: label,
                  onPressed: action,
                  icon: Icon(icon, size: 20, color: color),
                ),
            if (loaded.cards.isNotEmpty) selectionToggle(),
          ],
        );
      },
    );
  }

  @override
  Widget buildContent(BuildContext context, BaseState state) {
    final loaded = state as GroupLoaded;
    final group = loaded.group;
    final cards = loaded.cards;
    final books = CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverLayoutBuilder(
          builder: (context, constraints) {
            final overflow = TitleBar.titleOverflows(context, group.name, constraints.crossAxisExtent);
            return SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (overflow) Text(group.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    if (group.summary.isNotEmpty) Text(group.summary, style: TextStyle(color: colorScheme.onSurfaceVariant, height: 1.55)),
                  ],
                ),
              ),
            );
          },
        ),
        if (cards.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CommonEmptyView(hintText: '暂无收录内容'),
            ),
          )
        else
          BookDisplayView(cards: cards, asSliver: true, selectedIds: selectedIds, onSelectionChanged: selecting ? toggleSelected : null),
        if (cards.isNotEmpty) SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 12)),
      ],
    );
    return Column(
      children: [
        TitleBar(
          titleBuilder: selecting ? selectionTitle : null,
          title: selecting ? '已选 ${selectedIds.length} 项' : group.name,
          singleLine: true,
          actions: [
            if (selecting)
              selectionToggle()
            else if (isDesktop)
              IconButton(tooltip: '刷新当前页', onPressed: _loading ? null : _refresh, icon: const Icon(Icons.refresh_rounded)),
          ],
        ),
        IgnorePointer(
          ignoring: _loading,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: _toolbar(loaded)),
        ),
        Expanded(
          child: isDesktop
              ? (_loading ? const PageLoadingView() : books)
              : EasyRefresh(
                  onRefresh: _refresh,
                  onLoad: loaded.hasMore ? _loadMore : null,
                  child: books,
                ),
        ),
        if (isDesktop && (loaded.totalPages > 1 || loaded.size > 20))
          BookPagination(
            page: loaded.page,
            total: loaded.totalPages < 1 ? 1 : loaded.totalPages,
            pageSize: loaded.size,
            onSizeChanged: (size) => _refresh(page: loaded.page * loaded.size ~/ size, size: size),
            onChanged: (page) => _refresh(page: page, size: loaded.size),
          ),
      ],
    );
  }
}
