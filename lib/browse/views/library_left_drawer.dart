import 'package:material_ui/material_ui.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/browse/models/library.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/common/platform_value.dart';

/// @author: wuhb
/// @createdOn 2025/11/27
class LibraryLeftDrawer extends StatelessWidget {
  final List<Library> libraries;
  final String currentLibraryId;
  final Function(String) onLibrarySelected;

  const LibraryLeftDrawer({
    super.key,
    required this.libraries,
    required this.currentLibraryId,
    required this.onLibrarySelected,
  });

  /// 显示库选择抽屉
  static void show(BuildContext context, {
    required List<Library> libraries,
    required String currentLibraryId,
    required Function(String) onLibrarySelected,
  }) {
    ReaderPanel.show(
      context,
      alignment: Alignment.centerLeft,
      builder: (_) {
        return LibraryLeftDrawer(
          libraries: libraries,
          currentLibraryId: currentLibraryId,
          onLibrarySelected: (libraryId) {
            SmartDialog.dismiss();
            onLibrarySelected(libraryId);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final panel = ReaderPanel(
      title: '切换书库',
      icon: Icons.local_library_outlined,
      alignment: Alignment.centerLeft,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: libraries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final library = libraries[index];
          final active = library.id == currentLibraryId;
          return ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const Icon(Icons.folder_open_rounded),
            title: Text(library.name),
            selected: active,
            selectedTileColor: colors.primaryContainer,
            selectedColor: colors.onPrimaryContainer,
            trailing: active ? const Icon(Icons.check_circle_rounded) : null,
            onTap: () => onLibrarySelected(library.id),
          );
        },
      ),
    );
    final size = MediaQuery.sizeOf(context);
    final width = isLargeScreen(size) ? 360.0 : (size.width * .76).clamp(0.0, 320.0);
    return SizedBox(width: width, child: panel);
  }
}
