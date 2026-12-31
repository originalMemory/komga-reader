import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/user/pages/reading_excerpts_page.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/router/detail_page.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/browse/pages/book_page.dart';
import 'package:komga_reader/browse/pages/all_recommendations_page.dart';
import 'package:komga_reader/browse/pages/library_page.dart';
import 'package:komga_reader/browse/pages/search_page.dart';
import 'package:komga_reader/browse/pages/series_page.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:komga_reader/browse/views/group_contents.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/mobile_navigation.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/pages/reader_page.dart';
import 'package:komga_reader/read/helper/mobile_reading.dart';
import 'package:komga_reader/user/pages/footprints_page.dart';
import 'package:komga_reader/user/pages/desktop_my_home_page.dart';
import 'package:komga_reader/user/pages/login_page.dart';
import 'package:komga_reader/user/pages/local_book_page.dart';
import 'package:komga_reader/user/pages/recent_files_page.dart';
import 'package:komga_reader/user/pages/read_record_page.dart';
import 'package:komga_reader/user/pages/reading_analysis_page.dart';
import 'package:komga_reader/user/pages/book_history_page.dart';
import 'package:komga_reader/user/pages/annual_report_page.dart';
import 'package:komga_reader/user/pages/record_calendar_page.dart';
import 'package:komga_reader/user/pages/settings_page.dart';

/// 路由参数类型
/// BookPage 参数
class BookPageExtra {
  final Book? book;
  final Series? series;
  final String? heroTag;
  final String? readListId;
  final Map<String, String> coverTags;

  BookPageExtra({
    this.book,
    this.series,
    this.heroTag,
    this.readListId,
    this.coverTags = const {},
  });
}

/// SeriesPage 参数
class SeriesPageExtra {
  final Series series;
  final String? heroTag;

  SeriesPageExtra({required this.series, this.heroTag});
}

/// ReadListPage 参数
class ReadListPageExtra {
  final String readListId;

  ReadListPageExtra({required this.readListId});
}

/// CollectionDetailPage 参数
class CollectionDetailPageExtra {
  final String collectionId;

  CollectionDetailPageExtra({required this.collectionId});
}

/// 应用路由配置
class AppRouter {
  AppRouter._();

  static final _rootNavigatorKey = GlobalKey<NavigatorState>();

  static NavigatorState? get navigator => _rootNavigatorKey.currentState;
  static String? initialBookPath;

  static void leaveReader(BuildContext context) {
    if (ReaderWindow.contains(context)) {
      ReaderWindow.close();
    } else if (initialBookPath != null) {
      WindowCaption.closeWindow();
    } else {
      context.pop();
    }
  }

  /// 全局路由配置
  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    observers: [if (!isDesktop) MobileReading.instance],
    initialLocation: initialBookPath == null ? Routes.home : Routes.readerForFile(initialBookPath!),
    initialExtra: initialBookPath,
    redirect: _handleRedirect,
    routes: [
      // 登录页面
      GoRoute(
        path: Routes.login,
        pageBuilder: (context, state) => _buildPage(
          context,
          state,
          const LoginPage(),
        ),
      ),

      // 桌面端：使用 DesktopMyHomePage
      // 移动端：使用 ShellRoute + 底部导航
      if (isDesktop) ...[
        GoRoute(
          path: Routes.recentFiles,
          pageBuilder: (context, state) => _buildPage(context, state, const RecentFilesPage()),
        ),
        // 桌面端主页
        GoRoute(
          path: Routes.home,
          pageBuilder: (context, state) => _buildPage(
            context,
            state,
            const DesktopMyHomePage(),
          ),
        ),
        // 桌面端其他路径重定向到主页
        GoRoute(
          path: Routes.library,
          redirect: (_, _) => Routes.home,
        ),
        GoRoute(
          path: Routes.data,
          redirect: (_, _) => Routes.home,
        ),
        GoRoute(
          path: Routes.search,
          redirect: (_, _) => Routes.home,
        ),
        GoRoute(
          path: Routes.settings,
          redirect: (_, _) => Routes.home,
        ),
      ] else ...[
        // 移动端：使用 StatefulShellRoute 底部导航
        StatefulShellRoute(
          navigatorContainerBuilder: (context, shell, children) => TabPages(index: shell.currentIndex, children: children),
          builder: (context, state, navigationShell) {
            return MobileScaffold(navigationShell: navigationShell);
          },
          branches: [
            _tab(Routes.home, (_) => AllRecommendationsPage.create()),
            _tab(Routes.library, (state) => LibraryPage.create(initialLibraryId: state.uri.queryParameters['libraryId'])),
            _tab(Routes.data, (_) => const FootprintsPage()),
            _tab(Routes.settings, (_) => const SettingsPage()),
          ],
        ),
        GoRoute(path: Routes.search, pageBuilder: (context, state) => _buildPage(context, state, SearchPage.create())),
      ],

      // 独立页面
      GoRoute(
        path: Routes.book,
        pageBuilder: (context, state) {
          final extra = state.extra as BookPageExtra?;
          return _buildPage(
            context,
            state,
            BookPage.create(
              book: extra?.book,
              series: extra?.series,
              heroTag: extra?.heroTag,
              readListId: extra?.readListId,
              coverTags: extra?.coverTags ?? const {},
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.series,
        pageBuilder: (context, state) {
          final extra = state.extra as SeriesPageExtra;
          return _buildPage(
            context,
            state,
            SeriesPage.create(
              series: extra.series,
              heroTag: extra.heroTag,
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.readList,
        pageBuilder: (context, state) {
          final extra = state.extra as ReadListPageExtra;
          return _buildPage(
            context,
            state,
            GroupContents.create(GroupKind.readList, extra.readListId),
          );
        },
      ),
      GoRoute(
        path: Routes.collection,
        pageBuilder: (context, state) {
          final extra = state.extra as CollectionDetailPageExtra;
          return _buildPage(
            context,
            state,
            GroupContents.create(GroupKind.collection, extra.collectionId),
          );
        },
      ),
      GoRoute(
        path: Routes.readingExcerpts,
        pageBuilder: (context, state) => _buildPage(context, state, const ReadingExcerptsPage()),
      ),
      GoRoute(
        path: Routes.readRecord,
        pageBuilder: (context, state) => _buildPage(
          context,
          state,
          ReadRecordPage.create(),
        ),
      ),
      GoRoute(
        path: Routes.bookHistory,
        pageBuilder: (context, state) => _buildPage(context, state, BookHistoryPage(book: state.extra as Book)),
      ),
      GoRoute(
        path: Routes.annualReport,
        pageBuilder: (context, state) => _buildPage(context, state, const AnnualReportPage()),
      ),
      GoRoute(
        path: Routes.readingAnalysis,
        pageBuilder: (context, state) => _buildPage(context, state, const ReadingAnalysisPage()),
      ),
      GoRoute(
        path: Routes.recordCalendar,
        pageBuilder: (context, state) => _buildPage(
          context,
          state,
          const RecordCalendarPage(),
        ),
      ),
      GoRoute(
        path: Routes.localBook,
        pageBuilder: (context, state) => _buildPage(
          context,
          state,
          LocalBookPage.create(),
        ),
      ),

      // 阅读器页面
      for (final route in [Routes.epubReader, Routes.mangaReader])
        GoRoute(
          path: route,
          pageBuilder: (context, state) => _buildPage(context, state, readerPage(state.extra)),
        ),
    ],
  );

  static StatefulShellBranch _tab(String path, Widget Function(GoRouterState) build) {
    return StatefulShellBranch(
      routes: [
        GoRoute(
          path: path,
          pageBuilder: (_, state) => NoTransitionPage(key: state.pageKey, child: build(state)),
        ),
      ],
    );
  }

  /// 路由守卫
  static String? _handleRedirect(BuildContext context, GoRouterState state) {
    if (isDesktop && state.matchedLocation == Routes.recentFiles) return null;
    if (isDesktop && (state.matchedLocation == Routes.epubReader || state.matchedLocation == Routes.mangaReader)) {
      if (state.extra case String() || EpubReaderExtra(book: null) || MangaReaderExtra(book: null)) return null;
    }
    final isLoggedIn = GlobalConstant.instance.komgaUser != null;
    final isLoginPage = state.matchedLocation == Routes.login;

    // 未登录且不在登录页，跳转到登录页
    if (!isLoggedIn && !isLoginPage) {
      return Routes.login;
    }

    return null;
  }

  /// 构建页面（使用 iOS 风格的页面过渡）
  static Page<T> _buildPage<T>(
    BuildContext context,
    GoRouterState state,
    Widget child,
  ) {
    final path = state.uri.path;
    final reader = path == Routes.epubReader || path == Routes.mangaReader;
    final width = switch (path) {
      Routes.book || Routes.series || Routes.collection || Routes.readList || Routes.localBook => 1280.0,
      Routes.readingExcerpts || Routes.readRecord || Routes.readingAnalysis || Routes.annualReport || Routes.recentFiles => 1000.0,
      Routes.bookHistory => 760.0,
      Routes.recordCalendar => 700.0,
      _ => null,
    };
    if (isDesktop && width != null) child = Center(child: SizedBox(width: width, child: child));
    if (!reader && path != Routes.home) {
      final scene = switch (path) {
        Routes.book => Ornament.detail,
        Routes.series => Ornament.series,
        Routes.search => Ornament.search,
        Routes.collection || Routes.readList => Ornament.groups,
        Routes.localBook || Routes.recentFiles => Ornament.local,
        Routes.readingExcerpts || Routes.readRecord || Routes.bookHistory => Ornament.history,
        Routes.recordCalendar => Ornament.calendar,
        Routes.readingAnalysis || Routes.annualReport => Ornament.analysis,
        _ => Ornament.login,
      };
      child = NavigationBackdrop(scene: scene, child: child);
    }
    if (isDesktop) {
      // 独立窗口换书时根路由的 pageKey 不变，阅读器和键盘焦点要一同重建。
      child = CallbackShortcuts(
        key: reader ? ObjectKey(state.extra) : null,
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (reader) {
              leaveReader(context);
            } else if (context.canPop()) {
              context.pop();
            }
          },
        },
        // 首页和图书详情自行获取焦点，外层抢先聚焦会让页面收不到方向键。
        child: path == Routes.home || path == Routes.book ? child : Focus(autofocus: true, child: child),
      );
    }
    if (path == Routes.book || path == Routes.series) {
      return DetailPage<T>(key: state.pageKey, child: child, series: path == Routes.series);
    }
    return CupertinoPage<T>(key: state.pageKey, name: reader ? path : null, child: child);
  }
}
