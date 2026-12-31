part of 'epub_left_drawer.dart';

class _SearchHint extends StatelessWidget {
  final String message;
  const _SearchHint(this.message);

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
    ),
  );
}

class _BookSearch extends StatefulWidget {
  final EpubReaderBaseCubit reader;
  final ValueChanged<EpubSearchHit> onSelected;
  final bool autofocus;
  const _BookSearch(this.reader, this.onSelected, this.autofocus);

  @override
  State<_BookSearch> createState() => _BookSearchState();
}

class _BookSearchState extends State<_BookSearch> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late final search = widget.reader.search;
  late final input = TextEditingController(text: search.query);
  late final ScrollController scroll = ScrollController(initialScrollOffset: search.scroll, keepScrollOffset: false)
    ..addListener(() => search.scroll = scroll.offset);
  Timer? task;

  @override
  void initState() {
    super.initState();
    final position = widget.reader.curIndex;
    if ((search.scope == SearchScope.chapter && search.position?.chapter != position.chapter) ||
        (search.scope == SearchScope.before && search.position != position)) {
      search.reset(search.query, search.scope, position);
    }
    _start();
  }

  @override
  void dispose() {
    task?.cancel();
    search.closePanel();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _change(String value, SearchScope scope) {
    task?.cancel();
    if (scroll.hasClients) scroll.jumpTo(0);
    final start = value.trim() == search.query ? search.selectionStart : null;
    setState(() => search.reset(value, scope, widget.reader.curIndex, selectionStart: start));
    if (search.running) task = Timer(const Duration(milliseconds: 240), _start);
  }

  void _open(int index) {
    final hit = search.resolve(index);
    ReaderPanel.dismiss(context);
    widget.onSelected(hit);
  }

  void _start() => search.start(() => setState(() {}));

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colors = Theme.of(context).colorScheme;
    final before = search.scope == SearchScope.before;
    final hits = search.chapters;
    final running = search.running;
    final warning = search.error ?? (search.skipped == 0 ? null : '有 ${search.skipped} 章无法读取，已跳过');
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: CompactSearchField(
            controller: input,
            hint: '输入人名或原句',
            onChanged: (value) => _change(value, search.scope),
            autofocus: widget.autofocus && search.query.isEmpty,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: PanelOptions(
            labels: const {SearchScope.book: '全书', SearchScope.chapter: '当前章', SearchScope.before: '当前位置前'},
            value: search.scope,
            onChanged: (value) => _change(input.text, value),
          ),
        ),
        if (search.query.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: [
                if (running)
                  const Expanded(child: LinearProgressIndicator(minHeight: 3))
                else
                  Expanded(child: Text('${search.counts.length} 章 · ${hits.length} 处', style: Theme.of(context).textTheme.labelMedium)),
                if (before && hits.isNotEmpty) ...[
                  TextButton(onPressed: () => _open(0), child: const Text('首次出现')),
                  TextButton(onPressed: () => _open(hits.length - 1), child: const Text('上一次')),
                ],
              ],
            ),
          ),
        if (warning != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(warning, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.error)),
          ),
        Expanded(
          child: ListView.builder(
            controller: scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + 18),
            itemCount: hits.isEmpty ? 1 : hits.length,
            itemBuilder: (context, index) {
              if (hits.isEmpty) {
                if (search.query.isEmpty) return const _SearchHint('输入关键词，或在正文选词搜索');
                if (running || warning != null) return const SizedBox.shrink();
                return _SearchHint(before ? '当前位置前没有匹配的正文' : '没有找到匹配的正文');
              }
              final chapter = hits[index];
              final hit = search.preview(index);
              final first = index == 0 || hits[index - 1] != chapter;
              final title = first ? widget.reader.manifest.chapterTitle(chapter) : '';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (first)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      color: colors.primary.withValues(alpha: .08),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title.isEmpty ? '第 ${chapter + 1} 章' : title,
                              style: TextStyle(color: colors.primary, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text('${search.counts[chapter]} 处', style: TextStyle(color: colors.primary, fontSize: 12)),
                        ],
                      ),
                    ),
                  InkWell(
                    onTap: () => _open(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: hit.before),
                            TextSpan(
                              text: hit.content,
                              style: TextStyle(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                                backgroundColor: colors.primary.withValues(alpha: .15),
                              ),
                            ),
                            TextSpan(text: hit.after),
                          ],
                        ),
                        style: const TextStyle(height: 1.55),
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 20, endIndent: 20),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
