import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/browse/models/series_info_row_vo.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/browse/views/komga_icon_button.dart';
import 'package:collection/collection.dart';

/// @author wuhb
/// @createdOn 2025/12/20
class SeriesInfoRowView extends StatelessWidget {
  final SeriesInfoRowVO vo;
  final ValueChanged<Series> onUpdated;

  const SeriesInfoRowView({super.key, required this.vo, required this.onUpdated});

  Future<({SeriesStatus status, bool locked})?> _pickStatus(BuildContext context) {
    var status = vo.status;
    var locked = vo.statusLock;
    return BookDialog.show<({SeriesStatus status, bool locked})>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (_, refresh) => BookDialog(
          title: '系列状态',
          icon: Icons.collections_bookmark_outlined,
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('取消')),
            FilledButton(
              onPressed: status == SeriesStatus.unknown || (status == vo.status && locked == vo.statusLock)
                  ? null
                  : () => Navigator.pop(dialog, (status: status, locked: locked)),
              child: const Text('保存'),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              PanelOptions<SeriesStatus>(
                labels: {
                  for (final option in SeriesStatus.values)
                    if (option != SeriesStatus.unknown) option: option.name(),
                },
                value: status,
                onChanged: (value) => refresh(() => status = value),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('锁定状态'),
                subtitle: Text(
                  locked
                      ? '刷新元数据时保留当前状态'
                      : vo.oneshot
                      ? '未锁定时，刷新元数据会将单行本恢复为已完结'
                      : '允许刷新元数据时覆盖状态',
                ),
                value: locked,
                onChanged: (value) => refresh(() => locked = value),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editStatus(BuildContext context) async {
    final choice = await _pickStatus(context);
    if (choice == null || !context.mounted) return;
    SmartDialog.showLoading(msg: '正在保存系列状态');
    try {
      final updated = await KomgaRepo().updateSeriesStatus(vo.id, choice.status, locked: choice.locked);
      if (updated == null) {
        SmartDialog.showNotify(msg: '已保存系列状态，重新加载详情失败', notifyType: NotifyType.warning);
      } else {
        EventUtil.fire(SeriesUpdatedEvent(updated));
        if (context.mounted) onUpdated(updated);
      }
    } catch (_) {
      SmartDialog.showNotify(msg: '更新系列状态失败，请检查权限和网络', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  @override
  Widget build(BuildContext context) {
    final libraryName = GlobalConstant.instance.libraries.firstWhereOrNull((lib) => lib.id == vo.libraryId)?.name ?? '';

    final colors = Theme.of(context).colorScheme;
    final editable = GlobalConstant.instance.komgaUser?.isAdmin == true;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          if (libraryName.isNotEmpty)
            KomgaIconButton(
              icon: Icons.library_books_outlined,
              label: libraryName,
              onPressed: () => _navigateToLibrary(context, vo.libraryId),
            ),
          if (editable)
            Material(
              color: colors.primary.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _editStatus(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      if (vo.statusLock) Icon(Icons.lock_outline_rounded, size: 13, color: colors.primary),
                      Text(vo.status.name(), style: TextStyle(fontSize: 13, color: colors.primary)),
                      Icon(Icons.expand_more_rounded, size: 16, color: colors.primary),
                    ],
                  ),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(color: colors.cardFill, borderRadius: BorderRadius.circular(10)),
              child: Text(vo.status.name(), style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant)),
            ),
        ],
      ),
    );
  }

  /// 跳转到库页面并切换到指定库
  void _navigateToLibrary(BuildContext context, String libraryId) {
    // 发送切换库事件（用于库页面已经加载的情况，因为 StatefulShellRoute 会保持状态）
    EventUtil.fire(SwitchLibraryEvent(libraryId: libraryId));
    // 通过查询参数跳转到库页面（用于首次加载的情况）
    context.go('${Routes.library}?libraryId=$libraryId');
  }
}
