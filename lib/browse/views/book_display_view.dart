import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderSliverGrid;
import 'package:komga_reader/common/model/book.dart';

import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/browse/views/common_card.dart';
import 'package:komga_reader/common/platform_value.dart';

class BookDisplayView extends StatelessWidget {
  final List<CommonCardVo> cards;
  final String Function(int index)? caption;
  final ScrollController? controller;
  final bool asSliver;
  final Map<String, CommonCardVo>? downloads;
  final VoidCallback? onPopBack;
  final Set<String> selectedIds;
  final ValueChanged<String>? onSelectionChanged;

  const BookDisplayView({
    super.key,
    required this.cards,
    this.caption,
    this.controller,
    this.asSliver = false,
    this.downloads,
    this.onPopBack,
    this.selectedIds = const {},
    this.onSelectionChanged,
  });

  static const _inset = 18.0;
  static const _gap = 16.0;
  static const _rowGap = 18.0;

  @override
  Widget build(BuildContext context) {
    final targetWidth = isLargeScreen(MediaQuery.sizeOf(context)) ? 166.0 : 126.0;
    if (asSliver) {
      return SliverLayoutBuilder(builder: (_, constraints) => _grid(_layout(constraints.crossAxisExtent, targetWidth)));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final embedded = !constraints.hasBoundedHeight;
        final layout = _layout(constraints.maxWidth, targetWidth);
        return CustomScrollView(
          controller: controller,
          shrinkWrap: embedded,
          primary: embedded ? false : null,
          physics: embedded ? const NeverScrollableScrollPhysics() : null,
          slivers: [_grid(layout)],
        );
      },
    );
  }

  (int, double) _layout(double extent, double targetWidth) {
    final available = extent - 2 * _inset + _gap;
    final columns = math.max(1, (available / targetWidth).round());
    return (columns, available / columns - _gap);
  }

  Widget _grid((int, double) layout) {
    final (columns, width) = layout;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(_inset, 12, _inset, asSliver ? 8 : 16),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: _gap,
          mainAxisSpacing: _rowGap,
          mainAxisExtent: CommonCard.heightFor(width) + (caption == null ? 0 : 26),
        ),
        itemCount: cards.length,
        itemBuilder: (context, index) {
          final card = cards[index];
          final cover = CommonCard(
            width: width,
            vo: card,
            download: card.data is Book && downloads != null ? downloads![card.id] : null,
            onPopBack: onPopBack,
            visibleCovers: () => _visibleCovers(context),
            selected: selectedIds.contains(card.id),
            onSelectionChanged: onSelectionChanged == null ? null : () => onSelectionChanged!(card.id),
          );
          if (caption == null) return cover;
          return Column(
            children: [
              cover,
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface.withValues(alpha: .82),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(caption!(index), style: Theme.of(context).textTheme.bodySmall, maxLines: 1),
              ),
            ],
          );
        },
      ),
    );
  }

  // 只在进入详情时记录可见书卡，避免返回动画飞向缓存区或其他分区的封面。
  Map<String, String> _visibleCovers(BuildContext context) {
    final grid = context.findRenderObject() as RenderSliverGrid;
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final visible = <String, String>{};
    for (var child = grid.firstChild; child != null; child = grid.childAfter(child)) {
      final item = cards[grid.indexOf(child)];
      if (item.data is Book && screen.overlaps(child.localToGlobal(Offset.zero) & child.size)) {
        visible[item.id] = item.heroTag;
      }
    }
    return visible;
  }
}
