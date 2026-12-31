import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:material_ui/material_ui.dart';

class ReaderModeSelector extends StatelessWidget {
  final bool manga;
  final bool expanded;
  final String? epubId;
  const ReaderModeSelector({super.key, this.epubId, this.manga = false, this.expanded = false});

  @override
  Widget build(BuildContext context) {
    final prefs = GlobalConstant.instance;
    if (epubId case final id?) {
      final key = prefs.epubModeKey(id);
      return ValueListenableBuilder(
        valueListenable: prefs.commonBox.listenable(keys: [key]),
        builder: (_, box, _) => PanelOptions<String>(
          labels: {'': '跟随全局', for (final mode in EpubDisplayMode.values) mode.name: mode.label},
          value: box.get(key, defaultValue: ''),
          onChanged: (mode) => mode.isEmpty ? box.delete(key) : box.put(key, mode),
        ),
      );
    }
    final colors = Theme.of(context).colorScheme;
    return ValueListenableBuilder(
      valueListenable: manga ? prefs.mangaReadModeListenable : prefs.epubDisplayModeListenable,
      builder: (_, _, _) => SegmentedButton<Enum>(
        showSelectedIcon: false,
        expandedInsets: expanded ? EdgeInsets.zero : null,
        style: SegmentedButton.styleFrom(
          visualDensity: expanded && isLargeScreen(MediaQuery.sizeOf(context))
              ? VisualDensity.standard
              : VisualDensity.compact,
          backgroundColor: expanded ? colors.surface.withValues(alpha: .48) : null,
          selectedBackgroundColor: expanded ? colors.primaryContainer : null,
          selectedForegroundColor: expanded ? colors.onPrimaryContainer : null,
          side: expanded ? BorderSide(color: colors.outlineVariant) : null,
          shape: expanded ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)) : null,
          padding: const EdgeInsets.symmetric(horizontal: 6),
        ),
        segments: [
          if (manga) ...[
            const ButtonSegment(
              value: MangaReadMode.online,
              icon: Icon(Icons.cloud_outlined, size: 17),
              label: Text('在线阅读'),
            ),
            const ButtonSegment(
              value: MangaReadMode.local,
              icon: Icon(Icons.download_rounded, size: 17),
              label: Text('下载阅读'),
            ),
          ] else
            for (final mode in EpubDisplayMode.values)
              ButtonSegment(
                value: mode,
                icon: Icon(
                  mode == EpubDisplayMode.textExtraction ? Icons.subject_rounded : Icons.language_rounded,
                  size: 17,
                ),
                label: Text(mode.label),
              ),
        ],
        selected: {manga ? prefs.mangaReadMode : prefs.epubDisplayMode},
        onSelectionChanged: (modes) {
          final mode = modes.single;
          if (mode is MangaReadMode) prefs.mangaReadMode = mode;
          if (mode is EpubDisplayMode) prefs.epubDisplayMode = mode;
        },
      ),
    );
  }
}
