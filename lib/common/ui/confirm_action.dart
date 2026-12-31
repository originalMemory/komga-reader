import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  Widget? summary,
  bool destructive = false,
}) async {
  final colors = Theme.of(context).colorScheme;
  // SmartDialog 侧栏与应用的 Navigator 位于不同的浮层。
  final inPanel = Navigator.maybeOf(context) == null;
  Widget build(BuildContext dialogContext) {
    void close(bool result) {
      if (inPanel) {
        SmartDialog.dismiss(status: SmartStatus.dialog, result: result);
      } else {
        Navigator.pop(dialogContext, result);
      }
    }

    return BookDialog(
      onClose: () => close(false),
      title: title,
      icon: destructive ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
      destructive: destructive,
      actions: [
        TextButton(onPressed: () => close(false), child: const Text('取消')),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: colors.error, foregroundColor: colors.onError)
              : null,
          onPressed: () => close(true),
          child: Text(action),
        ),
      ],
      child: summary == null
          ? Text(message)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [summary, const SizedBox(height: 16), Text(message)],
            ),
    );
  }

  final confirmed = inPanel
      ? await ReaderPanel.show<bool>(
          context,
          alignment: Alignment.center,
          builder: (ctx) => withPanelEscape(build(ctx)),
        )
      : await BookDialog.show<bool>(context: context, builder: build);
  return confirmed == true;
}
