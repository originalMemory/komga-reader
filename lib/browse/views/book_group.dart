import 'package:komga_reader/common/ui/landscape.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/router/app_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/browse/models/komga_collection.dart';
import 'package:komga_reader/browse/models/read_list.dart';
import 'package:komga_reader/browse/views/komga_thumb_view.dart';
import 'package:komga_reader/common/global_constant.dart';

enum GroupKind {
  collection('收藏', Icons.folder_special_outlined),
  readList('阅读列表', Icons.playlist_add_check_rounded);

  final String label;
  final IconData icon;
  const GroupKind(this.label, this.icon);
}

class BookGroup {
  final GroupKind kind;
  final String id;
  final String name;
  final List<String> ids;
  final DateTime modified;
  final String summary;

  BookGroup.collection(KomgaCollection value)
    : kind = GroupKind.collection,
      id = value.id,
      name = value.name,
      ids = value.seriesIds,
      modified = value.lastModifiedDate,
      summary = '';
  BookGroup.readList(ReadList value)
    : kind = GroupKind.readList,
      id = value.id,
      name = value.name,
      ids = value.bookIds,
      modified = value.lastModifiedDate,
      summary = value.summary.trim();

  Future<bool?> open(BuildContext context) => kind == GroupKind.collection
      ? context.push<bool>(Routes.collection, extra: CollectionDetailPageExtra(collectionId: id))
      : context.push<bool>(Routes.readList, extra: ReadListPageExtra(readListId: id));

  String get countLabel => kind == GroupKind.collection ? '${ids.length} 个系列' : '${ids.length} 本';
  String coverUrl(String member) {
    final path = kind == GroupKind.collection ? 'series' : 'books';
    return '${GlobalConstant.instance.baseUrl}/api/v1/$path/$member/thumbnail';
  }
}

class GroupCovers extends StatelessWidget {
  final BookGroup group;
  final double height;
  const GroupCovers(this.group, {super.key, this.height = 62});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final covers = group.ids.take(3).toList();
    final width = height * .69;
    return SizedBox(
      width: height * 1.16,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (covers.isEmpty)
            CircleAvatar(
              backgroundColor: colors.primaryContainer,
              child: Icon(group.kind.icon, color: colors.primary),
            ),
          for (final i in [if (covers.length >= 2) 1, if (covers.length == 3) 2, if (covers.isNotEmpty) 0])
            Transform.translate(
              offset: Offset(i == 0 ? 0 : (i == 1 ? -1 : 1) * height * .20, i == 0 ? 0 : -height * .04),
              child: Transform.rotate(
                angle: i == 0
                    ? 0
                    : i == 1
                    ? -.13
                    : .13,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(1, 2))],
                  ),
                  child: KomgaThumbView(
                    vo: KomgaThumbVo(url: group.coverUrl(covers[i])),
                    width: width,
                    height: height * .94,
                    borderRadius: const BorderRadius.all(Radius.circular(5)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GroupTile extends StatelessWidget {
  final BookGroup group;
  final VoidCallback onTap;
  final Widget trailing;
  final bool selected;
  const GroupTile({super.key, required this.group, required this.onTap, required this.trailing, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colors.primaryContainer : colors.cardFill,
      shape: colors.cardShape(17, selected: selected),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: cardAccent(context, Ornament.forItem(group.id)),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 13, 10, 13),
            child: Row(
              children: [
                GroupCovers(group),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        [group.countLabel, if (group.summary.isNotEmpty) group.summary].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
