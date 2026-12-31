import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/side_navigation.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/browse/cubits/library_cubit.dart';
import 'package:komga_reader/browse/cubits/library_content_cubit.dart';
import 'package:komga_reader/browse/models/library.dart';
import 'package:komga_reader/browse/pages/recommend_page.dart';
import 'package:komga_reader/browse/pages/library_content_page.dart';
import 'package:komga_reader/browse/views/library_left_drawer.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/extension/extension.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/page_state.dart';

/// @author wuhb
/// @createdOn 2025/11/27
class LibraryPage extends StatefulWidget {
  final String? initialLibraryId;

  const LibraryPage({super.key, this.initialLibraryId});

  static Widget create({String? initialLibraryId}) {
    return BlocProvider(
      create: (_) => LibraryCubit(initialLibraryId: initialLibraryId),
      child: LibraryPage(initialLibraryId: initialLibraryId),
    );
  }

  @override
  State<StatefulWidget> createState() => _LibraryPageState();
}

class _LibraryPageState extends CommonPageState<LibraryPage, LibraryCubit> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget buildContent(BuildContext context, BaseState state) {
    if (state is! LibraryLoaded) {
      return const SizedBox.shrink();
    }
    final libraries = GlobalConstant.instance.libraries;
    final currentLibrary = libraries.firstWhereOrNull((lib) => lib.id == state.libraryId);
    final tabRadius = BorderRadius.circular(13);

    final size = MediaQuery.sizeOf(context);
    final pinned =
        (isDesktop ? size.width >= 1180 : isTablet(size) && size.width >= 1024) && currentLibrary != null && libraries.length > 1;
    final content = Column(
      children: [
        if (currentLibrary != null && !pinned)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _showLibraryDrawer(libraries, currentLibrary.id),
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              currentLibrary.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.swap_horiz_rounded, color: colorScheme.primary, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            '切换书库',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colorScheme.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isLargeScreen(size)) const SearchButton(),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 660),
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: GlassSurface(
              tone: GlassTone.bar,
              radius: 17,
              padding: const EdgeInsets.all(4),
              child: TabBar(
                controller: _tabController,
                labelPadding: EdgeInsets.zero,
                labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(gradient: jadeGradient(colorScheme), borderRadius: tabRadius),
                splashBorderRadius: tabRadius,
                labelColor: colorScheme.onPrimary,
                tabs: [
                  for (final label in const ['推荐', '系列', '图书', '收藏', '阅读列表'])
                    Tab(
                      height: 38,
                      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        TabBarView(
          controller: _tabController,
          children: [
            if (state.loading)
              const PageLoadingView()
            else if (state.failed)
              CommonErrorView(onTap: () => cubit.loadRecommendVo(showLoading: true))
            else
              RecommendPage(vos: state.recommendItemVos, onRefresh: () => cubit.loadRecommendVo()),
            BlocProvider<LibraryContentCubit>(
              key: ValueKey('series-${state.libraryId}'),
              create: (_) => SeriesLibraryContentCubit(libraryId: state.libraryId),
              child: const LibraryContentPage(),
            ),
            BlocProvider<LibraryContentCubit>(
              key: ValueKey('books-${state.libraryId}'),
              create: (_) => BookLibraryContentCubit(libraryId: state.libraryId),
              child: const LibraryContentPage(),
            ),
            BlocProvider<LibraryContentCubit>(
              key: ValueKey('collections-${state.libraryId}'),
              create: (_) => CollectionLibraryContentCubit(libraryId: state.libraryId),
              child: const LibraryContentPage(),
            ),
            BlocProvider<LibraryContentCubit>(
              key: ValueKey('readLists-${state.libraryId}'),
              create: (_) => ReadListLibraryContentCubit(libraryId: state.libraryId),
              child: const LibraryContentPage(),
            ),
          ],
        ).expanded(),
      ],
    );
    return Row(
      children: [
        if (pinned)
          SidebarSurface(
            width: 202,
            inset: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text('我的书库', style: Theme.of(context).textTheme.titleMedium),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [
                      for (final library in libraries)
                        ListTile(
                          selected: library.id == state.libraryId,
                          selectedTileColor: colorScheme.primaryContainer,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          leading: const Icon(Icons.folder_open_rounded, size: 20),
                          title: Tooltip(
                            message: library.name,
                            child: Text(library.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          onTap: () => cubit.switchLibrary(library.id),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        Expanded(child: content),
      ],
    );
  }

  void _showLibraryDrawer(List<Library> libraries, String currentLibraryId) {
    LibraryLeftDrawer.show(
      context,
      libraries: libraries,
      currentLibraryId: currentLibraryId,
      onLibrarySelected: (libraryId) {
        if (libraryId != currentLibraryId) {
          cubit.switchLibrary(libraryId);
        }
      },
    );
  }
}
