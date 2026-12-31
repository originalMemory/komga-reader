import 'dart:ui' show SemanticsRole;

import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/ui/side_navigation.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/user/cubits/local_book_cubit.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/browse/models/recommend_vo.dart';
import 'package:komga_reader/browse/views/book_display_view.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/page_state.dart';

class RecommendPage extends StatefulWidget {
  final List<RecommendItemVo> vos;
  final Future<IndicatorResult> Function() onRefresh;
  final bool home;
  final LocalBookLoaded? downloads;

  const RecommendPage({super.key, required this.vos, required this.onRefresh, this.home = false, this.downloads});

  @override
  State<RecommendPage> createState() => _RecommendPageState();
}

class _RecommendPageState extends State<RecommendPage> {
  RecommendType? _filter;
  static const _size = 48.0;
  static const _gap = 10.0;
  final _headings = {for (final type in RecommendType.values) type: GlobalKey()};

  Future<IndicatorResult> _refresh() {
    BookAgent.instance.retryFailedCovers();
    return widget.onRefresh();
  }

  void _jumpTo(RecommendType type) {
    final heading = _headings[type]!.currentContext;
    if (heading == null) return;
    Scrollable.ensureVisible(
      heading,
      duration: UiMotion.of(context, const Duration(milliseconds: 350)),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sections = widget.vos.where((vo) => vo.cards.isNotEmpty).toList();
    final current = sections.where((s) => s.type == RecommendType.keepReading).firstOrNull?.cards.first.data as Book?;
    final showSections = sections.length > 1;
    final downloads = widget.downloads;
    final showResume = widget.home && downloads == null && current != null;
    const edge = 14.0;
    final colors = Theme.of(context).colorScheme;
    final bottomSpace = edge + (showSections ? _size + _gap : 0) + (showResume ? _size + _gap : 0);
    final filter = isDesktop && sections.any((s) => s.type == _filter) ? _filter : null;
    final search = widget.home && !isLargeScreen(MediaQuery.sizeOf(context));
    final grid = CustomScrollView(
      key: isDesktop ? ValueKey(filter) : null,
      slivers: [
        if (downloads != null) SliverToBoxAdapter(child: _offlineHeader(context, downloads, sections.isNotEmpty)),
        if (search && sections.isEmpty && downloads == null)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: BookSectionHeading('推荐', action: SearchButton()),
            ),
          ),
        if (sections.isEmpty)
          if (downloads != null && downloads.cards.isNotEmpty)
            BookDisplayView(cards: downloads.cards, asSliver: true, downloads: downloads.byId)
          else
            SliverFillRemaining(
              hasScrollBody: false,
              child: CommonEmptyView(hintText: downloads == null ? '暂无推荐图书' : '暂无下载图书'),
            ),
        for (final section in sections.where((s) => filter == null || s.type == filter)) ...[
          if (filter == null)
            SliverToBoxAdapter(
              key: isDesktop ? null : _headings[section.type],
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: BookSectionHeading(
                  section.type.title,
                  ornament: switch (section.type) {
                    RecommendType.keepReading => Ornament.bookmark,
                    RecommendType.onDeck => Ornament.home,
                    RecommendType.recentlyReleasedBooks => Ornament.calendar,
                    RecommendType.recentlyAddedBooks => Ornament.local,
                    RecommendType.recentlyAddedSeries => Ornament.library,
                    RecommendType.recentlyUpdatedSeries => Ornament.backup,
                    RecommendType.recentlyReadBooks => Ornament.history,
                  },
                  action: search && section == sections.first ? const SearchButton() : null,
                ),
              ),
            ),
          BookDisplayView(cards: section.cards, asSliver: true, downloads: downloads?.byId),
        ],
        if (!isDesktop) SliverToBoxAdapter(child: SizedBox(height: bottomSpace)),
      ],
    );
    if (isDesktop && sections.isEmpty && downloads != null) return grid;
    if (isDesktop) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      if (bounds.maxWidth < 660) {
                        return GlassMenuButton<RecommendType?>(
                          context,
                          tooltip: '筛选推荐',
                          position: PopupMenuPosition.under,
                          constraints: const BoxConstraints.tightFor(width: 224),
                          borderRadius: BorderRadius.circular(12),
                          items: [
                            for (final type in <RecommendType?>[null, ...sections.map((s) => s.type)])
                              CheckedPopupMenuItem(
                                checked: type == filter,
                                onTap: () => setState(() => _filter = type),
                                child: Text(type?.title ?? '全部推荐'),
                              ),
                          ],
                          child: SizedBox(
                            height: kMinInteractiveDimension,
                            child: Row(
                              children: [
                                Expanded(child: Text(filter?.title ?? '全部推荐', overflow: TextOverflow.ellipsis)),
                                const Icon(Icons.expand_more_rounded),
                              ],
                            ),
                          ),
                        );
                      }
                      return Wrap(
                        spacing: 6,
                        children: [
                          for (final type in <RecommendType?>[null, ...sections.map((s) => s.type)])
                            ChoiceChip(
                              label: Text(type?.title ?? '全部'),
                              selected: filter == type,
                              showCheckmark: false,
                              onSelected: (_) => setState(() => _filter = type),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                IconButton(tooltip: '刷新推荐', onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
                if (showResume)
                  Tooltip(
                    message: current.displayTitle,
                    child: FilledButton.icon(
                      style: jadeButtonStyle(colors),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: const Text('继续阅读'),
                      onPressed: () =>
                          BookAgent.instance.openReader(context, bookId: current.id, book: current, incognito: false),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: grid),
        ],
      );
    }
    return Stack(
      children: [
        EasyRefresh(onRefresh: _refresh, child: grid),
        Positioned(
          right: edge,
          bottom: edge,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: _gap,
            children: [
              if (showSections) _sectionMenu(context, sections),
              if (showResume)
                SizedBox.square(
                  dimension: _size,
                  child: FloatingActionButton(
                    heroTag: null,
                    tooltip: '继续阅读《${current.displayTitle}》',
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: const CircleBorder(),
                    elevation: 4,
                    onPressed: () =>
                        BookAgent.instance.openReader(context, bookId: current.id, book: current, incognito: false),
                    child: const Icon(Icons.menu_book_rounded),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _offlineHeader(BuildContext context, LocalBookLoaded downloads, bool cached) {
    final resume = downloads.visible.where((item) => item.lastRead > 0 && item.card.progress < 1).firstOrNull?.card;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: GlassSurface(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(cached ? '正在显示上次推荐' : '暂时无法连接 Komga'),
              subtitle: Text('本地图书 · 已下载 ${downloads.books.length} 本'),
              onTap: () => context.push(Routes.localBook),
              trailing: TextButton(onPressed: _refresh, child: const Text('重试')),
            ),
            if (resume != null) ...[
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: Text(resume.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Text('继续阅读'),
                onTap: () => BookAgent.instance.openReader(
                  context, bookId: resume.id, book: resume.data as Book, incognito: false, offline: true,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionMenu(BuildContext context, List<RecommendItemVo> sections) {
    return GlassSurface(
      tone: GlassTone.overlay,
      radius: _size / 2,
      child: Builder(
        builder: (button) => IconButton(
          tooltip: '跳转到分区',
          icon: Icon(Icons.format_list_bulleted_rounded, color: Theme.of(context).colorScheme.primary),
          constraints: const BoxConstraints.tightFor(width: _size, height: _size),
          onPressed: () async {
            final navigator = Navigator.of(button);
            final overlay = navigator.overlay!.context.findRenderObject() as RenderBox;
            final box = button.findRenderObject() as RenderBox;
            final anchor = box.localToGlobal(Offset(-_gap, box.size.height), ancestor: overlay);
            final type = await navigator.push(
              _SectionMenuRoute(
                sections: sections,
                right: overlay.size.width - anchor.dx,
                bottom: overlay.size.height - anchor.dy,
                reduced: MediaQuery.disableAnimationsOf(button),
                barrierLabel: MaterialLocalizations.of(button).menuDismissLabel,
              ),
            );
            if (mounted && type != null) _jumpTo(type);
          },
        ),
      ),
    );
  }
}

class _SectionMenuRoute extends PopupRoute<RecommendType> {
  _SectionMenuRoute({
    required this.sections,
    required this.right,
    required this.bottom,
    required this.reduced,
    required this.barrierLabel,
  }) : super(traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop);

  final List<RecommendItemVo> sections;
  final double right;
  final double bottom;
  final bool reduced;

  @override
  final String barrierLabel;
  @override
  bool get barrierDismissible => true;
  @override
  Color? get barrierColor => null;
  @override
  Duration get transitionDuration => reduced ? Duration.zero : UiMotion.standard;
  @override
  Duration get reverseTransitionDuration => reduced ? Duration.zero : const Duration(milliseconds: 140);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final t = Curves.easeOutCubic.transform(animation.value);
    return SafeArea(
      minimum: EdgeInsets.fromLTRB(8, 8, right, bottom),
      child: Align(
        alignment: Alignment.bottomRight,
        child: Transform.translate(
          offset: const Offset(8, 8) * (1 - t),
          child: Transform.scale(
            alignment: Alignment.bottomRight,
            scale: .88 + .12 * t,
            child: Opacity(opacity: t, child: child),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      role: SemanticsRole.menu,
      scopesRoute: true,
      namesRoute: true,
      label: '跳转到分区',
      explicitChildNodes: true,
      child: SizedBox(
        width: 224,
        child: GlassSurface(
          tone: GlassTone.overlay,
          radius: 16,
          child: SingleChildScrollView(
            padding: GlassMenuButton.contentPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final section in sections) _item(section, colors)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(RecommendItemVo section, ColorScheme colors) => PopupMenuItem(
    value: section.type,
    child: Row(
      children: [
        Icon(
          switch (section.type) {
            RecommendType.keepReading => Icons.menu_book_rounded,
            RecommendType.onDeck => Icons.bookmarks_outlined,
            RecommendType.recentlyReleasedBooks => Icons.auto_awesome_outlined,
            RecommendType.recentlyAddedBooks => Icons.add_box_outlined,
            RecommendType.recentlyAddedSeries => Icons.library_books_outlined,
            RecommendType.recentlyUpdatedSeries => Icons.update_rounded,
            RecommendType.recentlyReadBooks => Icons.history_rounded,
          },
          size: 19,
          color: colors.primary,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(section.type.title, style: const TextStyle(fontSize: 15))),
        Text('${section.cards.length}', style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant)),
      ],
    ),
  );
}
