import 'dart:math' show max;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:komga_reader/read/views/bookmark_list.dart';
import 'package:komga_reader/read/views/manga_thumbnail.dart';
import 'package:material_ui/material_ui.dart';

class MangaNavigation extends StatefulWidget {
  final MangaReaderCubit reader;
  final ValueChanged<int> onJump;
  const MangaNavigation({super.key, required this.reader, required this.onJump});

  static void show(BuildContext context, MangaReaderCubit reader, ValueChanged<int> onJump) {
    final theme = Theme.of(context);
    ReaderPanel.show(
      context,
      alignment: Alignment.centerLeft,
      builder: (_) => Theme(
        data: theme,
        child: MangaNavigation(reader: reader, onJump: onJump),
      ),
    );
  }

  @override
  State<MangaNavigation> createState() => _MangaNavigationState();
}

class _MangaNavigationState extends State<MangaNavigation> {
  ScrollController? _contents;
  ScrollController? _preview;

  @override
  void dispose() {
    _contents?.dispose();
    _preview?.dispose();
    super.dispose();
  }

  void _jump(int page) {
    ReaderPanel.dismiss(context);
    widget.onJump(page);
  }

  @override
  Widget build(BuildContext context) {
    final reader = widget.reader;
    return ReaderPanel(
      reading: true,
      title: reader.bookName,
      alignment: Alignment.centerLeft,
      icon: Icons.auto_stories_rounded,
      child: BlocBuilder<MangaReaderCubit, MangaReaderLoaded>(
        bloc: reader,
        builder: (context, state) => ReaderPanelTabs(
          tabs: {
            if (state.pages.chapters.isNotEmpty) '目录': _chapters(state),
            '预览': _grid(state),
            if (!reader.incognito)
              '书签  ${state.bookmarks.length}': BookmarkList.manga(
                state: state,
                onSelected: (mark) => widget.onJump(mark.position),
              ),
          },
        ),
      ),
    );
  }

  Widget _chapters(MangaReaderLoaded state) => LayoutBuilder(
    builder: (context, box) {
      final chapters = state.pages.chapters;
      final current = chapters.lastIndexWhere((item) => item.page <= state.page);
      final colors = Theme.of(context).colorScheme;
      const height = 54.0;
      _contents ??= ScrollController(initialScrollOffset: max(0, (current + .5) * height - box.maxHeight / 2));
      return ListView.builder(
        controller: _contents,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: chapters.length,
        itemExtent: height,
        itemBuilder: (_, i) {
          final chapter = chapters[i];
          return ListTile(
            selected: i == current,
            selectedTileColor: colors.primaryContainer,
            selectedColor: colors.onPrimaryContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: Text(chapter.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Text('第 ${chapter.page + 1} 页'),
            onTap: () => _jump(chapter.page),
          );
        },
      );
    },
  );

  Widget _grid(MangaReaderLoaded state) => LayoutBuilder(
    builder: (context, box) {
      final colors = Theme.of(context).colorScheme;
      final marked = {for (final mark in state.bookmarks) mark.position};
      const gap = 10.0;
      final height = (box.maxWidth - 32 - 2 * gap) / 3 * 1.42 + 28;
      final offset = (state.spreadStart ~/ 3 + .5) * (height + gap) - box.maxHeight / 2;
      _preview ??= ScrollController(initialScrollOffset: max(0, offset));
      return GridView.builder(
        controller: _preview,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisExtent: height,
          crossAxisSpacing: gap,
          mainAxisSpacing: gap,
        ),
        itemCount: state.pages.length,
        itemBuilder: (context, i) {
          final current = state.showsPage(i);
          return InkWell(
            onTap: () => _jump(i),
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: [
                Expanded(
                  child: MangaThumbnail(state: state, page: i, marked: marked.contains(i)),
                ),
                const SizedBox(height: 5),
                Text(
                  '第 ${i + 1} 页',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: current ? FontWeight.bold : FontWeight.normal,
                    color: current ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
