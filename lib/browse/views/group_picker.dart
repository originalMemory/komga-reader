import 'package:material_ui/material_ui.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';

class GroupPicker extends StatefulWidget {
  final Alignment alignment;
  final GroupKind kind;
  final String memberId;
  final List<BookGroup> groups;

  const GroupPicker({super.key, required this.alignment, required this.kind, required this.memberId, required this.groups});

  static Future<bool?> show(BuildContext context, {required GroupKind kind, required String memberId}) async {
    final repo = KomgaRepo();
    final route = ModalRoute.of(context);
    var dismissed = false;
    final List<BookGroup> groups;
    final dismiss = ReaderWindow.loading(context, '正在加载${kind.label}…', onDismiss: () => dismissed = true);
    try {
      groups = kind == GroupKind.collection
          ? (await repo.getCollectionsList(size: 500, unpaged: true)).content.map(BookGroup.collection).toList()
          : (await repo.getReadListsList(size: 500, unpaged: true)).content.map(BookGroup.readList).toList();
      if (dismissed || !context.mounted || route?.isCurrent == false) return null;
    } catch (_) {
      if (!dismissed && context.mounted && route?.isCurrent != false) {
        ReaderWindow.notice('加载${kind.label}失败，请重试', type: NotifyType.error, context: context);
      }
      return null;
    } finally {
      if (!dismissed) await dismiss();
    }
    if (!context.mounted || route?.isCurrent == false) return null;
    final alignment = ReaderPanel.quickAlignment;
    return ReaderPanel.show<bool>(
      context,
      alignment: alignment,
      builder: (_) => GroupPicker(alignment: alignment, kind: kind, memberId: memberId, groups: groups),
    );
  }

  @override
  State<GroupPicker> createState() => _GroupPickerState();
}

class _GroupPickerState extends State<GroupPicker> {
  final _repo = KomgaRepo();
  final _name = TextEditingController();
  final _summary = TextEditingController();
  bool _creating = false;
  bool get _collection => widget.kind == GroupKind.collection;

  @override
  void dispose() {
    _name.dispose();
    _summary.dispose();
    super.dispose();
  }

  Future<void> _save([BookGroup? group]) async {
    final name = _name.text.trim();
    final id = widget.memberId;
    final remove = group != null && group.ids.contains(id);
    final verb =
        group == null
            ? '创建'
            : remove
            ? '移出'
            : '添加';
    final origin = View.of(context);
    final dismiss = ReaderWindow.loading(context, '$verb中…');
    try {
      if (group == null) {
        if (_collection) {
          await _repo.createCollection(seriesIds: [id], name: name, ordered: false);
        } else {
          await _repo.createReadList(bookIds: [id], name: name, ordered: false, summary: _summary.text.trim());
        }
      } else if (_collection) {
        final current = await _repo.getCollection(group.id);
        if (current.seriesIds.contains(id) == remove) {
          final ids = remove ? current.seriesIds.where((v) => v != id).toList() : [...current.seriesIds, id];
          await _repo.patchCollection(
            collectionId: current.id,
            seriesIds: ids,
            name: current.name,
            ordered: current.ordered,
          );
        }
      } else {
        final current = await _repo.getReadList(group.id);
        if (!current.bookIds.contains(id)) {
          await _repo.patchReadList(
            readListId: current.id,
            bookIds: [...current.bookIds, id],
            name: current.name,
            ordered: current.ordered,
            summary: current.summary,
          );
        }
      }
      if (!mounted) return;
      await ReaderPanel.dismiss(context, true);
      ReaderWindow.notice('已$verb「${group?.name ?? name}」', type: NotifyType.success, origin: origin);
    } catch (_) {
      ReaderWindow.notice('$verb失败', type: NotifyType.error, origin: origin);
    } finally {
      await dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    return ReaderPanel(
      alignment: widget.alignment,
      title: '${_creating ? '新建' : '添加到'}${kind.label}',
      icon: kind.icon,
      action: TextButton(onPressed: () => setState(() => _creating = !_creating), child: Text(_creating ? '返回' : '新建')),
      child: _creating ? _form() : _list(),
    );
  }

  Widget _list() {
    final kind = widget.kind;
    final groups = widget.groups;
    if (groups.isEmpty) {
      return Center(
        heightFactor: 2,
        child: FilledButton.icon(
          onPressed: () => setState(() => _creating = true),
          icon: const Icon(Icons.add),
          label: Text('新建${kind.label}'),
        ),
      );
    }
    final colors = Theme.of(context).colorScheme;
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final group = groups[i];
        final selected = group.ids.contains(widget.memberId);
        return GroupTile(
          group: group,
          selected: selected,
          trailing: Icon(
            selected
                ? (_collection ? Icons.remove_circle_outline_rounded : Icons.check_circle_rounded)
                : Icons.add_circle_outline_rounded,
            color: selected ? colors.onPrimaryContainer : colors.primary,
            semanticLabel: selected ? (_collection ? '移出收藏' : '已添加') : '添加',
          ),
          onTap: () {
            if (selected && !_collection) {
              ReaderWindow.notice('已在此阅读列表中', type: NotifyType.warning, context: context);
              return;
            }
            _save(group);
          },
        );
      },
    );
  }

  Widget _form() {
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          textInputAction: _collection ? TextInputAction.done : TextInputAction.next,
          decoration: InputDecoration(labelText: '${widget.kind.label}名称', prefixIcon: Icon(widget.kind.icon)),
        ),
        const SizedBox(height: 16),
        if (!_collection) ...[
          TextField(
            controller: _summary,
            maxLines: 4,
            minLines: 2,
            decoration: const InputDecoration(labelText: '简介（选填）', alignLabelWithHint: true),
          ),
          const SizedBox(height: 16),
        ],
        Text(_collection ? '当前系列将加入新收藏。' : '这本书将加入新列表，按发行日期排序。', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 22),
        ValueListenableBuilder(
          valueListenable: _name,
          builder:
              (_, value, _) =>
                  FilledButton(onPressed: value.text.trim().isEmpty ? null : () => _save(), child: const Text('创建并添加')),
        ),
      ],
    );
  }
}
