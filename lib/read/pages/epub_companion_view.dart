import 'package:komga_reader/common/ui/compact_search_field.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';
import 'package:komga_reader/read/views/epub_glossary_gallery.dart';
import 'package:komga_reader/read/views/epub_link.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

class EpubCompanionView extends StatelessWidget {
  final EpubReaderBaseCubit reader;
  const EpubCompanionView({super.key, required this.reader});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final body = BookBackdrop(
      panel: true,
      child: SafeArea(
        child: Column(
          children: [
            PanelHeader(
              title: reader.manifest.metadata.title,
              icon: Icons.collections_bookmark_outlined,
              onClose: () => Navigator.pop(context),
            ),
            Expanded(
              child: FutureBuilder(
                future: reader.companion,
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const Center(child: Text('无法读取随书内容'));
                  final data = snapshot.data;
                  if (data == null) return const PageLoadingView();
                  if (data.entries.isEmpty && data.images.isEmpty) return const Center(child: Text('本书没有随书资料或插画'));
                  return ReaderPanelTabs(
                    tabs: {
                      if (data.entries.isNotEmpty) '随书资料  ${data.entries.length}': BackdropGroup(child: _Entries(reader, data.entries)),
                      if (data.images.isNotEmpty) '全书插画  ${data.images.length}': _Album(reader, data.images),
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    return Dialog(
      constraints: const BoxConstraints(maxWidth: 840),
      insetPadding: wide ? const EdgeInsets.all(24) : EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(wide ? 24 : 0)),
      clipBehavior: Clip.antiAlias,
      child: body,
    );
  }
}

class _Entries extends StatefulWidget {
  final EpubReaderBaseCubit reader;
  final List<GlossaryEntry> entries;
  const _Entries(this.reader, this.entries);

  @override
  State<_Entries> createState() => _EntriesState();
}

class _EntriesState extends State<_Entries> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final query = _query.text.trim().toLowerCase();
    final matches = query.isEmpty
        ? widget.entries
        : widget.entries.where((entry) => entry.searchNames.any((name) => name.toLowerCase().contains(query))).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: CompactSearchField(controller: _query, hint: '查找名称或别名', onChanged: (_) => setState(() {})),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: matches.isEmpty ? 2 : matches.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return _source(colors);
              if (matches.isEmpty) {
                return const Center(
                  child: Padding(padding: EdgeInsets.all(25), child: Text('没有匹配的资料')),
                );
              }
              final entry = matches[index - 1];
              final previous = index > 1 ? matches[index - 2] : null;
              if (previous?.section == entry.section && previous?.path == entry.path) return _entry(entry);
              return Column(children: [_Heading(entry.section, entry.path.split('/').last), _entry(entry)]);
            },
          ),
        ),
      ],
    );
  }

  Widget _source(ColorScheme colors) => GlassSurface(
    child: ExpansionTile(
      dense: true,
      shape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 14),
      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      leading: Icon(Icons.source_outlined, size: 18, color: colors.primary),
      title: Text(
        '资料来源 · 本书 EPUB',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.primary),
      ),
      children: [
        Text(
          '通过 epub:type="glossary"、role="doc-glossary" 或 glossref 链接识别资料页。\n<dl> 中的 <dt> 是名称和别名，<dd> 是图文介绍。',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.6, color: colors.onSurfaceVariant),
        ),
      ],
    ),
  );

  Widget _entry(GlossaryEntry entry) {
    final reader = widget.reader;
    final colors = Theme.of(context).colorScheme;
    final subtitle = entry.names.length > 1 ? entry.names.skip(1).join(' · ') : entry.paragraphs.firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: GlassSurface(
        child: ListTile(
          contentPadding: const EdgeInsets.only(left: 12, right: 6),
          leading: entry.images.isEmpty
              ? CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(Icons.auto_stories_outlined, color: colors.primary),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image(
                    image: ResizeImage(EpubArtImage(reader.extractor, entry.images.first.path), width: 144),
                    width: 46,
                    height: 54,
                    alignment: Alignment.topCenter,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
                  ),
                ),
          title: Text(entry.names.first, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: subtitle == null ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: IconButton(
            tooltip: '搜索全文',
            icon: const Icon(Icons.manage_search_rounded),
            onPressed: () => Navigator.pop(context, entry.searchNames.first),
          ),
          onTap: () => showGlossaryCard(context, reader, entry, (chapter, anchor) async {
            Navigator.pop(context, (chapter, anchor));
          }, expanded: true),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String title;
  final String detail;
  const _Heading(this.title, this.detail);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(color: colors.primary, fontWeight: FontWeight.w700, fontSize: 16),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .39),
            child: Text(
              detail,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Album extends StatefulWidget {
  final EpubReaderBaseCubit reader;
  final List<EpubIllustration> images;
  const _Album(this.reader, this.images);

  @override
  State<_Album> createState() => _AlbumState();
}

class _AlbumState extends State<_Album> {
  AlbumFilter get filter => widget.reader.albumFilter;
  Set<String> previousImages = {};

  @override
  void initState() {
    super.initState();
    if (filter == AlbumFilter.before) _loadPreviousImages();
  }

  Future<void> _loadPreviousImages() async {
    final images = await widget.reader.previousImages();
    if (mounted) setState(() => previousImages = images);
  }

  void _filter(AlbumFilter value) {
    setState(() => widget.reader.albumFilter = value);
    if (value == AlbumFilter.before) _loadPreviousImages();
  }

  @override
  Widget build(BuildContext context) {
    final chapter = widget.reader.curIndex.chapter;
    final images = widget.images.where((image) => switch (filter) {
      AlbumFilter.all => true,
      AlbumFilter.body => !image.glossary,
      AlbumFilter.glossary => image.glossary,
      AlbumFilter.before => image.chapter != null &&
          (image.chapter! < chapter || image.chapter == chapter && previousImages.contains(image.anchor)),
    }).toList();
    final columns = MediaQuery.sizeOf(context).width >= 720 ? 3 : 2;
    final rows = <({int index, int count, bool heading})>[];
    for (var i = 0; i < images.length;) {
      final first = images[i];
      var n = 1;
      while (!first.wide &&
          n < columns &&
          i + n < images.length &&
          !images[i + n].wide &&
          images[i + n].group == first.group) {
        n++;
      }
      rows.add((index: i, count: n, heading: i == 0 || images[i - 1].group != first.group));
      i += n;
    }
    final start = rows.indexWhere((row) => (images[row.index].chapter ?? -1) >= widget.reader.curIndex.chapter);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: PanelOptions(
            labels: const {AlbumFilter.all: '全部', AlbumFilter.body: '正文', AlbumFilter.glossary: '图鉴', AlbumFilter.before: '当前位置前'},
            value: filter,
            onChanged: _filter,
          ),
        ),
        Expanded(
          child: rows.isEmpty
              ? Center(child: Text(filter == AlbumFilter.before ? '当前位置前暂无插画，可切换到「全部」' : '此分类暂无插画'))
              : ScrollablePositionedList.builder(
                  key: ValueKey(filter),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  initialScrollIndex: start < 0 ? rows.length - 1 : start,
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final row = rows[i];
                    final first = images[row.index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (row.heading) _Heading(first.title, first.glossary ? '图鉴' : '正文'),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int k = 0; k < (first.wide ? 1 : columns); k++) ...[
                              if (k != 0) const SizedBox(width: 12),
                              Expanded(child: k < row.count ? _tile(images, row.index + k) : const SizedBox.shrink()),
                            ],
                          ],
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _tile(List<EpubIllustration> images, int index) {
    final image = images[index];
    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: () => showEpubAlbum(
        context,
        widget.reader.extractor,
        images,
        index,
        (item) => Navigator.pop(context, (item.chapter!, item.anchor)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: image.wide ? 1.9 : .84,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  child: Image(
                    image: ResizeImage(
                      EpubArtImage(widget.reader.extractor, image.path, inline: image),
                      width: image.wide ? 900 : 500,
                      height: 640,
                      policy: ResizeImagePolicy.fit,
                    ),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
            ),
            if (image.caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  image.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
