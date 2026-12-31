import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';

mixin BookSelectionMixin<T extends StatefulWidget> on State<T> {
  bool selecting = false;
  final Set<String> selectedIds = {};

  void exitSelection() => setState(() {
    selecting = false;
    selectedIds.clear();
  });

  void toggleSelected(String id) => setState(() {
    if (!selectedIds.add(id)) selectedIds.remove(id);
  });

  Widget selectionTitle(Text title) => UiMotion.swap(context, selectedIds.length, title);

  Widget selectionToggle() => TextButton.icon(
    onPressed: selecting ? exitSelection : () => setState(() => selecting = true),
    icon: UiMotion.swap(context, selecting, Icon(selecting ? Icons.close_rounded : Icons.checklist_rounded, size: 18)),
    label: Text(selecting ? '取消' : '选择'),
  );

  Widget selectionActions({
    required Iterable<String> ids,
    required VoidCallback onAction,
    String actionLabel = '删除',
    IconData actionIcon = Icons.delete_outline_rounded,
    String allLabel = '全选',
  }) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => selectedIds.addAll(ids)),
          icon: const Icon(Icons.select_all_rounded, size: 18),
          label: Text(allLabel),
        ),
        TextButton.icon(
          onPressed: () {
            final inverted = ids.where((id) => !selectedIds.contains(id)).toSet();
            setState(
              () => selectedIds
                ..clear()
                ..addAll(inverted),
            );
          },
          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
          label: const Text('反选'),
        ),
        TextButton.icon(
          onPressed: selectedIds.isEmpty ? null : onAction,
          style: TextButton.styleFrom(foregroundColor: colors.error),
          icon: Icon(actionIcon, size: 18),
          label: Text(actionLabel),
        ),
      ],
    );
  }
}
