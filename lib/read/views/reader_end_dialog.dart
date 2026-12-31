import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:komga_reader/browse/views/group_picker.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/models/novel_read_config.dart';

/// 继续返回 true，退出返回 false，关闭或留在本页返回 null。
Future<bool?> showReaderEndDialog(
  BuildContext context,
  Book book, {
  Book? next,
  NextBookSource? source,
  bool random = false,
  bool filtered = false,
  Set<GroupKind>? missing,
  ValueChanged<GroupKind>? onAdded,
}) {
  final prompt = missing != null;
  final added = <GroupKind>{};
  return BookDialog.show<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (context, refresh) {
        final color = Theme.of(context).colorScheme.primary;
        Widget group(GroupKind kind) {
          final done = added.contains(kind);
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: Icon(kind.icon, color: color),
            title: Text('${done ? "已加入" : "添加到"}${kind.label}'),
            trailing: Icon(done ? Icons.check_rounded : Icons.chevron_right_rounded, size: 18),
            onTap: done
                ? null
                : () async {
                    final saved = await GroupPicker.show(
                      context,
                      kind: kind,
                      memberId: kind == GroupKind.collection ? book.seriesId : book.id,
                    );
                    if (saved == true && context.mounted && prompt) {
                      onAdded?.call(kind);
                      refresh(() => added.add(kind));
                    }
                  },
          );
        }

        return BookDialog(
          title: prompt ? '跳转前添加' : '本书已读完',
          icon: prompt ? Icons.bookmark_add_outlined : Icons.auto_stories_rounded,
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('留在本页')),
            FilledButton.tonal(
              onPressed: () => Navigator.pop(context, prompt),
              child: Text(prompt ? (added.length == missing.length ? '继续' : '跳过并继续') : '退出阅读'),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (next != null)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: Icon(Icons.menu_book_rounded, color: color),
                  title: Text(
                    '继续阅读 · ${source!.label} · ${random ? "随机" : "顺序"}${source == NextBookSource.library && filtered ? "（已筛选）" : ""}',
                  ),
                  subtitle: Text(
                    next.displayTitle.isEmpty ? next.name : next.displayTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () => Navigator.pop(context, true),
                )
              else if (!prompt)
                const Text('已启用的来源中没有可切换的下一本'),
              for (final kind in missing ?? GroupKind.values) group(kind),
            ],
          ),
        );
      },
    ),
  );
}
