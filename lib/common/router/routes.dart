/// 路由路径常量
/// @author wuhb
/// @createdOn 2025/12/31
abstract class Routes {
  // 认证相关
  static const login = '/login';

  // 主页面（底部导航）
  static const home = '/home';
  static const library = '/library';
  static const data = '/data';
  static const search = '/search';
  static const settings = '/settings';

  // 独立页面
  static const book = '/book';
  static const series = '/series';
  static const readList = '/read-list';
  static const collection = '/collection';
  static const readingExcerpts = '/reading-excerpts';
  static const readRecord = '/read-record';
  static const bookHistory = '/book-history';
  static const annualReport = '/annual-report';
  static const readingAnalysis = '/reading-analysis';
  static const recordCalendar = '/record-calendar';
  static const recentFiles = '/recent-files';
  static const localBook = '/local-book';

  // 阅读器页面
  static const epubReader = '/epub-reader';
  static const mangaReader = '/manga-reader';

  static String readerForFile(String path) => path.toLowerCase().endsWith('.epub') ? epubReader : mangaReader;
}

