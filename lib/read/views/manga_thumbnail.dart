import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:komga_reader/read/views/bookmark_ribbon.dart';
import 'package:material_ui/material_ui.dart';

class MangaThumbnail extends StatelessWidget {
  final MangaReaderLoaded state;
  final int page;
  final bool marked;

  const MangaThumbnail({super.key, required this.state, required this.page, this.marked = false});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final current = state.showsPage(page);
    final radius = BorderRadius.circular(12);
    final missing = Icon(Icons.broken_image_outlined, color: colors.onSurfaceVariant);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surfaceContainerHigh, borderRadius: radius),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: current ? colors.primary : colors.cardEdge, width: current ? 2.5 : .8),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (page < 0 || page >= state.pages.length)
            missing
          else
            Image(
              image: state.pages.thumbnail(page),
              fit: BoxFit.contain,
              frameBuilder: (_, child, frame, _) =>
                  frame == null ? Icon(Icons.image_outlined, color: colors.outline) : child,
              errorBuilder: (_, _, _) => missing,
            ),
          if (marked) const Positioned(top: 0, right: 10, child: BookmarkRibbon(animate: false)),
        ],
      ),
    );
  }
}
