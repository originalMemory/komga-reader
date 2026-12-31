import 'package:komga_reader/common/ui/compact_search_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/browse/models/sort_field.dart';
import 'package:komga_reader/browse/models/filter_vo.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/extension/widget_extension.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';

class LibraryFilterDrawer extends StatefulWidget {
  final FilterVo filterVo;
  final bool usesGenres;
  final Future<List<Author>> Function() loadAuthors;
  final List<StatusFilterType> statusTypes;
  final ValueChanged<FilterVo> onFilterChanged;

  const LibraryFilterDrawer({
    super.key,
    required this.filterVo,
    required this.usesGenres,
    required this.loadAuthors,
    required this.statusTypes,
    required this.onFilterChanged,
  });

  @override
  State<LibraryFilterDrawer> createState() => _LibraryFilterDrawerState();
}

class _LibraryFilterDrawerState extends State<LibraryFilterDrawer> {
  late FilterVo _filter = widget.filterVo;
  static const _match = {CombineType.anyOf: '任一', CombineType.allOf: '全部'};

  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _update(FilterVo filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
    widget.onFilterChanged(filter);
  }

  Widget _tagChip(String tag, [StateSetter? refresh]) {
    return _FilterChip(tag, _filter.tagStates[tag]!, (value) {
      _update(_filter.copyWith(tagStates: {..._filter.tagStates, tag: value}));
      refresh?.call(() {});
    });
  }

  Widget _authorChip(Author author, [StateSetter? refresh]) {
    final selected = _filter.selectedAuthors.contains(author);
    return _FilterChip(author.name, selected ? TagSelectionState.selected : TagSelectionState.unselected, (_) {
      final authors = [..._filter.selectedAuthors];
      if (!authors.remove(author)) authors.add(author);
      _update(_filter.copyWith(selectedAuthors: authors));
      refresh?.call(() {});
    });
  }

  Widget _group({required bool authors}) {
    final label = authors ? '作者' : widget.usesGenres ? '风格' : '标签';
    final tags = _filter.tagStates.entries.where((t) => t.value != TagSelectionState.unselected);
    final count = authors ? _filter.selectedAuthors.length : tags.length;
    final empty = !authors && _filter.tagStates.isEmpty;
    return PanelGroup(
      count == 0 ? label : '$label · $count',
      trailing: SizedBox(
        width: 126,
        child: PanelOptions(
          value: authors ? _filter.authorCombineType : _filter.tagCombineType,
          labels: _match,
          onChanged: (v) =>
              _update(authors ? _filter.copyWith(authorCombineType: v) : _filter.copyWith(tagCombineType: v)),
        ),
      ),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (authors)
              for (final author in _filter.selectedAuthors.take(4)) _authorChip(author)
            else
              for (final tag in tags.take(4)) _tagChip(tag.key),
            ActionChip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(authors ? Icons.person_outline_rounded : Icons.sell_outlined, size: 17),
              label: Text(
                empty
                    ? '暂无$label'
                    : count > 4
                    ? '查看全部$label'
                    : '选择$label',
              ),
              onPressed: empty ? null : () => _choose(authors, label),
            ),
          ],
        ),
      ],
    );
  }

  void _choose(bool authors, String label) {
    _query.clear();
    var authorList = authors ? widget.loadAuthors() : null;
    ReaderPanel.show(
      context,
      alignment: Alignment.centerRight,
      builder: (_) => StatefulBuilder(
        builder: (context, refresh) {
          final query = _query.text.trim().toLowerCase();
          return ReaderPanel(
            alignment: Alignment.centerRight,
            title: '选择$label',
            icon: authors ? Icons.person_outline_rounded : Icons.sell_outlined,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CompactSearchField(
                    controller: _query,
                    hint: '搜索$label',
                    onChanged: (_) => refresh(() {}),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: authors
                        ? FutureBuilder<List<Author>>(
                            future: authorList,
                            builder: (_, snapshot) {
                              if (snapshot.hasError) {
                                return Center(
                                  child: TextButton(
                                    onPressed: () => refresh(() => authorList = widget.loadAuthors()),
                                    child: const Text('加载失败，点此重试'),
                                  ),
                                );
                              }
                              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                              final matches = snapshot.requireData
                                  .where((a) => a.name.toLowerCase().contains(query))
                                  .toList();
                              return _choices(query, label, matches, (a) => _authorChip(a, refresh));
                            },
                          )
                        : _choices(
                            query,
                            label,
                            _filter.tagStates.keys.where((tag) => tag.toLowerCase().contains(query)).toList(),
                            (tag) => _tagChip(tag, refresh),
                          ),
                  ),
                ],
              ),
            ),
          ).paddingOnly(bottom: MediaQuery.viewInsetsOf(context).bottom);
        },
      ),
    );
  }

  Widget _choices<T>(String query, String label, List<T> items, Widget Function(T) chip) {
    if (items.isEmpty) return Center(child: Text('未找到$label'));
    Widget group(Iterable<T> values) => Wrap(spacing: 8, runSpacing: 8, children: values.map(chip).toList());
    const batchSize = 40;
    if (items.length <= batchSize) return SingleChildScrollView(key: ValueKey(query), child: group(items));
    return ListView.builder(
      key: ValueKey(query),
      itemCount: (items.length / batchSize).ceil(),
      itemBuilder: (_, i) =>
          Padding(padding: const EdgeInsets.only(bottom: 8), child: group(items.skip(i * batchSize).take(batchSize))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final sort = _filter.sortInfo;
    return ReaderPanel(
      alignment: Alignment.centerRight,
      title: '筛选与排序',
      icon: Icons.tune_rounded,
      action: TextButton(
        onPressed: () {
          _update(
            FilterVo(
              sortInfo: sort.copyWith(curFieldIndex: 0, direction: SortDirection.desc),
              tagStates: {for (final tag in _filter.tagStates.keys) tag: TagSelectionState.unselected},
            ),
          );
        },
        child: const Text('重置'),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        children: [
          PanelGroup(
            '状态',
            ornament: Ornament.info,
            children: [
              Text('点一次包含，再点排除，第三次取消', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in widget.statusTypes)
                    _FilterChip(type.label, _filter.statusFilters[type] ?? TagSelectionState.unselected, (value) {
                      _update(_filter.copyWith(statusFilters: {..._filter.statusFilters, type: value}));
                    }),
                ],
              ),
            ],
          ),
          _group(authors: false),
          _group(authors: true),
          PanelGroup(
            '排序',
            trailing: SizedBox(
              width: 126,
              child: PanelOptions(
                value: sort.direction,
                labels: const {SortDirection.desc: '降序', SortDirection.asc: '升序'},
                onChanged: (v) => _update(_filter.copyWith(sortInfo: sort.copyWith(direction: v))),
              ),
            ),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final (index, field) in sort.fields.indexed)
                    ChoiceChip(
                      label: Text(field.name),
                      selected: sort.curFieldIndex == index,
                      onSelected: (_) => _update(_filter.copyWith(sortInfo: sort.copyWith(curFieldIndex: index))),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    ).paddingOnly(bottom: MediaQuery.viewInsetsOf(context).bottom);
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final TagSelectionState state;
  final ValueChanged<TagSelectionState> onChanged;
  const _FilterChip(this.label, this.state, this.onChanged);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final excluded = state == TagSelectionState.excluded;
    final selected = state != TagSelectionState.unselected;
    final color = excluded ? colors.onErrorContainer : colors.onPrimaryContainer;
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      avatar: selected
          ? Icon(excluded ? Icons.remove_circle_outline_rounded : Icons.check_rounded, color: color, size: 17)
          : null,
      selectedColor: excluded ? colors.errorContainer : colors.primaryContainer,
      labelStyle: TextStyle(color: selected ? color : colors.onSurfaceVariant),
      onSelected: (_) => onChanged(switch (state) {
        TagSelectionState.unselected => TagSelectionState.selected,
        TagSelectionState.selected => TagSelectionState.excluded,
        TagSelectionState.excluded => TagSelectionState.unselected,
      }),
    );
  }
}
