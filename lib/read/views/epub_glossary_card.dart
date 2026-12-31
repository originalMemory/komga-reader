part of 'epub_link.dart';

Future<void> showGlossaryCard(
  BuildContext context,
  EpubReaderBaseCubit reader,
  GlossaryEntry entry,
  EpubJump jump, {
  bool expanded = false,
}) async {
  int chapterOf(String path) => reader.manifest.readingOrder.indexWhere((link) => link.resourcePath == path);

  final history = [entry];
  var chapter = chapterOf(entry.path);
  final pictures = <String, Uint8List?>{};
  final selected = await BookDialog.show<({int chapter, String anchor})>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, refresh) {
        final current = history.last;
        void change(VoidCallback action) {
          refresh(() {
            action();
            pictures.clear();
            if (history.last.path != current.path) chapter = chapterOf(history.last.path);
          });
        }

        Uint8List? imageAt(int index) => _readImage(reader.extractor, pictures, current.images[index].path);

        final wide = current.images.length > 1 && MediaQuery.sizeOf(context).width >= 760;
        return BookDialog(
          key: ObjectKey(current),
          width: wide ? 824 : 392,
          title: current.section,
          icon: Icons.menu_book_rounded,
          actions: [
            if (history.length > 1)
              TextButton.icon(
                onPressed: () => change(history.removeLast),
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: const Text('上一条'),
              ),
            if (chapter >= 0 && current.anchor.isNotEmpty)
              FilledButton.icon(
                onPressed: () => Navigator.pop(dialogContext, (chapter: chapter, anchor: current.anchor)),
                label: const Text('查看原文'),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                iconAlignment: IconAlignment.end,
              ),
          ],
          child: _GlossaryBody(current, reader.extractor, wide, expanded, imageAt, (uri) {
            final target = reader.glossary.resolve(uri.pathSegments.join('/'), Uri.decodeComponent(uri.fragment));
            if (target == null) return missingEpubLink();
            change(() => history.add(target));
          }),
        );
      },
    ),
  );
  if (selected == null || !context.mounted) return;
  await jump(selected.chapter, selected.anchor);
}

class _GlossaryBody extends StatelessWidget {
  final GlossaryEntry entry;
  final EpubHtmlExtractor book;
  final bool wide;
  final bool expanded;
  final Uint8List? Function(int) imageAt;
  final ValueChanged<Uri> onRelated;

  const _GlossaryBody(this.entry, this.book, this.wide, this.expanded, this.imageAt, this.onRelated);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final labelStyle = TextStyle(color: colors.primary, fontSize: 13, fontWeight: FontWeight.w600);

    final single = entry.images.length == 1 ? imageAt(0) : null;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Row(
          spacing: 14,
          children: [
            if (single case final bytes?)
              GestureDetector(
                onTap: () => showEpubImages(context, imageAt),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.memory(
                    bytes,
                    width: 98,
                    height: 136,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    cacheWidth: (98 * MediaQuery.devicePixelRatioOf(context)).round(),
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    entry.names.first,
                    style: TextStyle(color: colors.onSurface, fontSize: 23, height: 1.3, fontWeight: FontWeight.w700),
                  ),
                  if (entry.names.length > 1) Text(entry.names.skip(1).join(' · '), style: labelStyle),
                  for (final (label, value) in entry.facts)
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '$label  ', style: labelStyle),
                          TextSpan(text: value),
                        ],
                      ),
                      style: TextStyle(fontSize: 14, color: colors.onSurface),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (single != null && entry.images.first.caption.isNotEmpty)
          Text(entry.images.first.caption, style: labelStyle),
        for (final clip in entry.media) EpubMedia(clip, book),
        if (entry.paragraphs.isNotEmpty) const Divider(height: 1),
        for (final line in entry.paragraphs) SelectableText(line, style: const TextStyle(height: 1.65, fontSize: 16)),
        if (entry.related.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final link in entry.related.entries)
                ActionChip(
                  avatar: Icon(Icons.link_rounded, size: 17, color: colors.primary),
                  label: Text(link.key, style: labelStyle),
                  backgroundColor: colors.primaryContainer.withValues(alpha: .5),
                  side: BorderSide.none,
                  onPressed: () => onRelated(link.value),
                ),
            ],
          ),
        for (final detail in entry.spoilers.entries)
          if (expanded) ...[
            Text(detail.key, style: labelStyle),
            SelectableText(detail.value, style: const TextStyle(height: 1.65, fontSize: 16)),
          ] else
            ExpansionTile(
              title: Text(detail.key, style: labelStyle),
              tilePadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              collapsedShape: const Border(),
              shape: const Border(),
              children: [SelectableText(detail.value)],
            ),
      ],
    );
    if (entry.images.length < 2) return details;

    final gallery = GlossaryGallery(entry, imageAt);
    if (!wide) return Column(spacing: 16, children: [gallery, details]);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        SizedBox(width: 320, child: gallery),
        Expanded(child: details),
      ],
    );
  }
}
