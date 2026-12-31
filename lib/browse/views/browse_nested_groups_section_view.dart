import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/loading_view.dart';

class BrowseNestedGroupsSectionView extends StatefulWidget {
  final GroupKind detailKind;
  final String id;
  final Listenable reloadListenable;
  final VoidCallback onAdd;

  const BrowseNestedGroupsSectionView({
    super.key,
    required this.detailKind,
    required this.id,
    required this.reloadListenable,
    required this.onAdd,
  });

  @override
  State<BrowseNestedGroupsSectionView> createState() => _BrowseNestedGroupsSectionViewState();
}

class _BrowseNestedGroupsSectionViewState extends State<BrowseNestedGroupsSectionView> {
  final _repo = KomgaRepo();
  late Future<List<BookGroup>> _groups;

  @override
  void initState() {
    super.initState();
    _groups = _load();
    widget.reloadListenable.addListener(_reload);
  }

  @override
  void didUpdateWidget(BrowseNestedGroupsSectionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadListenable != oldWidget.reloadListenable) {
      oldWidget.reloadListenable.removeListener(_reload);
      widget.reloadListenable.addListener(_reload);
    }
    if (widget.id != oldWidget.id || widget.detailKind != oldWidget.detailKind) _groups = _load();
  }

  @override
  void dispose() {
    widget.reloadListenable.removeListener(_reload);
    super.dispose();
  }

  Future<List<BookGroup>> _load() async {
    if (widget.detailKind == GroupKind.collection) {
      return (await _repo.getSeriesCollections(widget.id)).map(BookGroup.collection).toList();
    }
    return (await _repo.getBookReadLists(widget.id)).map(BookGroup.readList).toList();
  }

  void _reload() => setState(() => _groups = _load());

  Future<void> _open(BookGroup group) async {
    await group.open(context);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.detailKind;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(kind.icon, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Text(kind.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const Spacer(),
              TextButton.icon(
                style: colors.sectionActionStyle,
                onPressed: widget.onAdd,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('添加'),
              ),
            ],
          ),
          FutureBuilder(
            key: ValueKey(widget.id),
            future: _groups,
            builder: (context, snapshot) {
              if (snapshot.hasError) return TextButton(onPressed: _reload, child: Text('加载${kind.label}失败，点击重试'));
              if (!snapshot.hasData) return const Center(child: LoadingBooks());
              final groups = snapshot.data!;
              if (groups.isEmpty) {
                return Text('尚未加入${kind.label}', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13));
              }
              return Column(
                spacing: 10,
                children: [
                  for (final group in groups)
                    GroupTile(
                      group: group,
                      trailing: Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
                      onTap: () => _open(group),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
