import 'package:flutter/services.dart' show MethodChannel, Uint8List;
import 'package:komga_reader/common/db/local_reading.dart';
import 'package:komga_reader/read/helper/reading_session.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/browse/models/series.dart' show ReadingDirection, Series;
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/helper/offline_index.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/helper/book_path.dart';
import 'package:komga_reader/common/file_utils.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:path/path.dart' as p;
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/model/book_pages.dart';
import 'package:komga_reader/read/models/manga_pages.dart';
import 'package:komga_reader/read/helper/mobile_reading.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:komga_reader/common/model/book_positions.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/models/epub_progress.dart';
import 'package:komga_reader/read/models/reading_progress.dart';
import 'package:komga_reader/read/utils/local_epub.dart';
import 'package:archive/archive.dart' show ZipDecoder;
import 'package:file_picker/file_picker.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/common/router/app_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/db/read_bookmark_dao.dart';

import 'dart:io';

enum DownloadState { missing, current, update, repair }

typedef BookDownload = ({CancelToken cancel, void Function(String stage, int? percent, String detail) report});
typedef DirectEpub = ({Book book, String path, EpubProgress progress, EpubIndex index});
typedef _EpubFiles = ({EpubManifest manifest, BookPositions positions});
typedef _Download = ({Book book, _EpubFiles? epub, List<BookPageInfo>? pages});
typedef _MappedBook = ({Book book, String path, int modified, Map<String, dynamic>? cache});

/// @author wuhb
/// @createdOn 2025/12/03
/// 图书信息辅助类，提供 manifest 和封面的获取与缓存
class BookAgent {
  BookAgent._();
  static final BookAgent _instance = BookAgent._();
  static BookAgent get instance => _instance;
  static const _keyManifest = 'manifest';
  static const _keyPositions = 'positions';
  static const _keyBook = 'book';
  static const _keyPages = 'pages';
  String get _directKey => 'direct-${GlobalConstant.instance.accountKey}';

  final downloadRevision = ValueNotifier(0);
  final KomgaRepo _repo = KomgaRepo();
  final Map<String, EpubManifest> _manifestCache = {};
  final Map<String, Future<String>> _coverCache = {};

  Future<bool> deleteBookmark(ReadBookmark mark) async {
    try {
      await DriftDB.instance.readBookmarkDao.del(mark);
      return true;
    } catch (_) {
      SmartDialog.showToast('删除书签失败');
      return false;
    }
  }

  /// 获取 manifest，优先从缓存获取，其次从本地文件，最后从网络获取
  Future<EpubManifest> getManifest(String bookId) async {
    // 先从缓存获取
    EpubManifest? manifest = _manifestCache[bookId];
    if (manifest != null) {
      return manifest;
    }

    // 从 metadata 目录获取
    final manifestData = await FileUtils.loadMetadataJson(bookId, _keyManifest);
    if (manifestData != null) {
      manifest = EpubManifest.fromJson(manifestData);
      _manifestCache[bookId] = manifest;
      return manifest;
    }

    // 从网络获取
    manifest = await _repo.getBookManifest(bookId);
    _manifestCache[bookId] = manifest;
    FileUtils.saveMetadataJson(bookId, _keyManifest, manifest);
    return manifest;
  }

  static String getCoverUrl(String bookId) {
    final baseUrl = GlobalConstant.instance.loginInfo?.baseUrl ?? '';
    return '$baseUrl/api/v1/books/$bookId/thumbnail';
  }

  void retryFailedCovers() {
    final failed = GlobalConstant.instance.failedThumbnailUrls;
    _coverCache.removeWhere((id, _) => failed.contains(getCoverUrl(id)));
    failed.clear();
  }

  Future<String> getCoverPath(String bookId) => _coverCache.putIfAbsent(bookId, () => _loadCoverPath(bookId));

  Future<String> _loadCoverPath(String bookId, {bool refresh = false, CancelToken? cancelToken}) async {
    final coverPath = refresh ? null : await FileUtils.getCoverFromMetaData(bookId);
    if (coverPath != null) return coverPath;

    // 从网络下载
    final coverUrl = getCoverUrl(bookId);
    if (GlobalConstant.instance.failedThumbnailUrls.contains(coverUrl) || GlobalConstant.instance.isThumbnailMissing(coverUrl)) {
      return GlobalConstant.defaultThumbnailUrl;
    }
    try {
      final imageBytes = await FileUtils.downloadToBytes(coverUrl, cancelToken: cancelToken);
      if (imageBytes == null || imageBytes.isEmpty) throw StateError('封面数据为空');
      final path = await FileUtils.saveCoverToMetadata(bookId, imageBytes);
      if (refresh) await ExtendedFileImageProvider(File(path)).evict();
      return path;
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) rethrow;
      GlobalConstant.instance.failedThumbnailUrls.add(coverUrl);
      if (e is DioException && e.response?.statusCode == 404) {
        await GlobalConstant.instance.markThumbnailMissing(coverUrl);
      }
      return GlobalConstant.defaultThumbnailUrl;
    }
  }

  /// 清除缓存
  void clearCache() {
    _manifestCache.clear();
    _coverCache.clear();
  }

  /// 打开阅读器
  /// [context] 上下文
  /// [bookId] 图书 ID
  /// [incognito] 是否无痕阅读
  /// [book] Book 对象，如果传入则不需要获取
  Future<void> openReader(
    BuildContext context, {
    required String bookId,
    required bool incognito,
    Book? book,
    bool offline = false,
    String? chapterHref,
    ReadBookmark? bookmark,
    ReadRecord? history,
    ReaderContinuedEvent? continuation,
  }) async {
    late final String route;
    late final Object extra;
    var readingLocalManga = false;
    final source = continuation == null ? null : ModalRoute.of(context);
    bool active() => continuation == null || MobileReading.canContinue(source);
    final origin = View.of(context);
    final dismiss = ReaderWindow.loading(context, '正在打开图书');
    try {
      final type = book?.media.mediaType;
      final review = history != null || (incognito && bookmark != null);
      final localManga = offline || GlobalConstant.instance.mangaReadMode == MangaReadMode.local;
      final useCopy = type == null || type == BookMediaType.epubZip || ((review || localManga) && type.isManga);
      final copy = useCopy ? await _validDownload(bookId, type) : null;
      final downloaded = copy?.book;
      if (review) offline = copy != null;
      if (offline && downloaded == null) {
        ReaderWindow.notice('下载副本已移除', origin: origin);
        return;
      }
      var mapped = offline ? null : await _mappedBook(bookId, book, downloaded, allowManga: localManga || review);
      var bookObj = offline ? downloaded!.withReadProgress(book?.readProgress) : mapped?.book ?? book ?? downloaded;
      // 从阅读记录等入口在线打开漫画时，下载时保存的 Book 不能代表当前远端进度。
      if (bookObj == null || (!offline && !localManga && book == null && bookObj.media.mediaType.isManga)) {
        bookObj = await _repo.getBook(bookId);
        mapped = await _mappedBook(bookId, bookObj, downloaded, allowManga: localManga || review);
      }
      if (!context.mounted || !active()) return;

      if (!incognito) await DriftDB.instance.bookInfoDao.insertIfAbsent(bookObj);

      final record = incognito || chapterHref != null || bookmark != null
          ? null
          : await DriftDB.instance.readRecordDao.getLastRecord(bookId: bookId);
      if (!context.mounted || !active()) return;
      if (bookObj.media.mediaType == BookMediaType.epubZip) {
        final direct = mapped == null ? null : await _readMappedEpub(mapped, copy, progress: _rebuildProgress(mapped.book));
        if (direct == null) {
          if (downloaded != null && downloaded.media.mediaType == BookMediaType.epubZip) {
            if (!_sameFile(downloaded, bookObj)) bookObj = downloaded.withReadProgress(bookObj.readProgress);
          } else if (!await downloadEpub(bookObj, active: active)) {
            return;
          }
        }
        final epub = await _prepareEpub(bookObj, incognito, chapterHref, direct, record, bookmark, active, history: history, local: copy?.epub);
        if (epub == null) return;
        extra = epub;
        route = Routes.epubReader;
      } else {
        readingLocalManga = bookObj.media.mediaType.isManga && (review ? offline || mapped != null : localManga);
        final direction = _seriesDirection(
          bookObj.seriesId,
          offline: readingLocalManga && (downloaded != null || mapped?.cache != null),
        );
        MangaPages? pages;
        if (readingLocalManga) {
          if (mapped == null && copy?.pages != null) bookObj = copy!.book.withReadProgress(bookObj.readProgress);
          pages = await _localManga(bookObj, copy, mapped, active);
        } else {
          try {
            pages = MangaPages.online(bookId, await _repo.getBookPages(bookId));
          } on DioException catch (error) {
            if (!bookObj.media.mediaType.isManga || error.response != null || CancelToken.isCancel(error)) rethrow;
            final fallback = copy ?? await _validDownload(bookId, bookObj.media.mediaType);
            if (fallback?.pages == null) rethrow;
            readingLocalManga = true;
            bookObj = fallback!.book.withReadProgress(bookObj.readProgress);
            pages = await _localManga(bookObj, fallback, null, active);
          }
        }
        final seriesDirection = await direction;
        if (pages == null) return;
        final historyPosition = history == null ? null : EpubReaderIndex.tryFromStored(history.endPosition);
        final historyPage = historyPosition?.chapter;
        if (history != null && (history.countType != ReadCountType.page || historyPage == null || historyPage >= pages.length)) {
          pages.close();
          SmartDialog.showToast('原书已变化，无法定位历史页码');
          return;
        }
        if (bookmark != null && (bookmark.position < 0 || bookmark.position >= pages.length)) {
          pages.close();
          SmartDialog.showToast('未找到书签原页，图书页数已变化');
          return;
        }
        if (!context.mounted || !active()) {
          pages.close();
          return;
        }
        final resume = incognito || bookmark != null || history != null ? null : mangaPosition(record, bookObj.readProgress, pages.length);
        extra = MangaReaderExtra(
          book: bookObj,
          seriesDirection: seriesDirection,
          pages: pages,
          incognito: incognito,
          initialPage: bookmark?.position ?? historyPage ?? resume?.index ?? 0,
          initialOffset: historyPosition?.scrollFraction ?? resume?.offset,
        );
        route = Routes.mangaReader;
      }
    } catch (e) {
      if (!active()) return;
      if (kDebugMode) debugPrint('打开图书失败: $e');
      ReaderWindow.notice(
        readingLocalManga ? '无法读取漫画原包，请重试或切换到在线阅读' : '打开图书失败',
        type: NotifyType.error,
        origin: origin,
      );
      return;
    } finally {
      if (active()) await dismiss();
    }
    if (!context.mounted || !active()) {
      if (extra is MangaReaderExtra) extra.pages.close();
      return;
    }
    await _showReader(context, route, extra, continuation != null);
    if (continuation != null && !incognito) EventUtil.fire(continuation);
  }

  static const localChannel = MethodChannel('komga/epub');

  static Future<T> withLocalAccess<T>(String path, Future<T> Function(Uint8List? bookmark) read) async {
    final bookmark = Platform.isMacOS ? LocalReading.bookmark(path) : null;
    if (bookmark == null) return read(null);
    final scope = await localChannel.invokeMethod<int>('beginAccess', bookmark);
    try {
      return await read(bookmark);
    } finally {
      if (scope != null) await localChannel.invokeMethod('endAccess', scope);
    }
  }

  static Future<Object> loadLocalBook(String path) {
    path = p.normalize(p.absolute(path));
    return withLocalAccess(path, (bookmark) => _readLocalBook(path, bookmark));
  }

  static Future<Object> _readLocalBook(String path, Uint8List? bookmark) async {
    final file = File(path);
    final DateTime modified;
    try {
      modified = await file.lastModified();
    } on PathNotFoundException catch (error) {
      // Windows 也将断开的磁盘和网络共享映射为 PathNotFoundException。
      if (Platform.isWindows) {
        final code = error.osError?.errorCode;
        if ((code != 2 && code != 3) || !await Directory(p.rootPrefix(path)).exists()) {
          throw const FileSystemException('无法访问文件位置，请检查磁盘或网络连接');
        }
      }
      if (LocalReading.removeMissing(path)) throw const FileSystemException('文件不存在，已移除最近打开记录');
      rethrow;
    }
    final access = Platform.isMacOS && GlobalConstant.instance.rememberLocalProgress
        ? await localChannel.invokeMethod<Uint8List>('bookmark', path) ?? bookmark
        : null;
    final name = p.basenameWithoutExtension(path);
    if (Routes.readerForFile(path) == Routes.mangaReader) {
      final pages = await MangaPages.external(path);
      try {
        final title = pages.title ?? name;
        await ReadingSession.flushLocal();
        final local = LocalReading.lookup(path, title, 'manga', pages.archiveImages);
        local?.accessBookmark = access;
        return MangaReaderExtra.local(pages, title, local);
      } catch (_) {
        pages.close();
        rethrow;
      }
    }
    final archive = ZipDecoder().decodeBytes(await file.readAsBytes(), throwOnError: true);
    final manifest = localManifest(archive, name, modified);
    final links = manifest.readingOrder.followedBy(manifest.resources.where((link) => link.type?.startsWith('image/') == true));
    await ReadingSession.flushLocal();
    final local = LocalReading.lookup(path, manifest.metadata.title, 'epub',
        links.map((link) => archive.findFile(link.resourcePath)).nonNulls);
    local?.accessBookmark = access;
    return EpubReaderExtra(
      book: null,
      epubPath: path,
      local: local,
      localArchive: archive,
      progress: EpubProgress(manifest, const BookPositions(positions: [], total: 0)),
      initialIndex: local?.epubIndex(manifest) ?? const EpubReaderIndex(chapter: 0, page: 0, totalPage: 0),
    );
  }

  static String localBookError(String path, Object? error) => switch (error) {
    PathNotFoundException() => '文件不存在',
    FileSystemException(path: '', :final message) => message,
    _ => Routes.readerForFile(path) == Routes.mangaReader
      ? '无法打开漫画，请检查压缩包是否包含可读图片'
      : '无法打开 EPUB，请检查文件和读取权限',
  };

  int _localRequest = 0;

  Future<void> openLocalBook(BuildContext context, [String? path]) async {
    int? request;
    late final Object extra;
    try {
      if (path == null) {
        final files = await FilePicker.pickFiles(
          dialogTitle: '打开本地图书',
          type: FileType.custom,
          allowedExtensions: localBookExtensions,
        );
        if (files.isEmpty || !context.mounted) return;
        path = files.single.uri.toFilePath();
      }
      if (!isLocalBookPath(path)) return;
      request = ++_localRequest;
      SmartDialog.showLoading(msg: '正在打开图书');
      extra = await loadLocalBook(path);
    } catch (e) {
      if (request != null && request != _localRequest) return;
      if (kDebugMode) debugPrint('本地图书打开失败: $e');
      SmartDialog.showNotify(msg: path == null ? '无法选择文件' : localBookError(path, e), notifyType: NotifyType.error);
      return;
    } finally {
      if (request == _localRequest) await SmartDialog.dismiss(status: SmartStatus.loading);
    }
    final current = AppRouter.router.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation;
    final replace = current == Routes.epubReader || current == Routes.mangaReader;
    if (replace && request == _localRequest) {
      // 文件关联可在目录或画面面板打开时换书，先让旧面板退出。
      AppRouter.navigator?.popUntil((route) => route is! PopupRoute);
      await SmartDialog.dismiss(status: SmartStatus.allDialog);
    }
    if (!context.mounted || request != _localRequest) {
      if (extra is MangaReaderExtra) extra.pages.close();
      return;
    }
    await _showReader(context, Routes.readerForFile(path), extra, replace);
  }

  Future<void> _showReader(BuildContext context, String route, Object extra, bool replaceCurrent) async {
    // 文件关联冷启动已是独立阅读器。继续阅读始终留在原窗口。
    if (AppRouter.initialBookPath == null && (ReaderWindow.open || (!replaceCurrent && ReaderWindow.enabled))) {
      if (await ReaderWindow.show(route, extra)) return;
      if (!context.mounted) {
        if (extra is MangaReaderExtra) extra.pages.close();
        return;
      }
    }
    if (replaceCurrent) {
      context.pushReplacement(route, extra: extra);
      return;
    }
    if (WindowCaption.enabled) {
      final request = _localRequest;
      await WindowCaption.beginReading();
      if (request != _localRequest) {
        if (extra is MangaReaderExtra) extra.pages.close();
        return;
      }
      if (!context.mounted) {
        if (extra is MangaReaderExtra) extra.pages.close();
        return WindowCaption.endReading();
      }
    }
    await context.push(route, extra: extra);
  }

  static void readerDisposed() {
    if (!WindowCaption.enabled || ReaderWindow.open || AppRouter.initialBookPath != null) return;
    // 换下一本也会销毁旧页面，继续沿用阅读窗口。
    final path = AppRouter.router.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation;
    if (path != Routes.epubReader && path != Routes.mangaReader) WindowCaption.endReading();
  }

  /// 从本地图书目录获取 manifest
  Future<EpubManifest?> getLocalManifest(String bookId) async {
    try {
      final localManifestData = await FileUtils.loadMetadataJson(bookId, _keyManifest);
      return localManifestData != null ? EpubManifest.fromJson(localManifestData) : null;
    } catch (_) {
      return null;
    }
  }

  Future<BookPositions?> getLocalPositions(String bookId) async {
    final data = await FileUtils.loadMetadataJson(bookId, _keyPositions);
    return data == null ? null : BookPositions.fromJson(data);
  }

  Future<BookPositions> getPositions(String bookId) async {
    final local = await getLocalPositions(bookId);
    if (local != null) return local;
    final positions = await _repo.getBookPositions(bookId);
    FileUtils.saveMetadataJson(bookId, _keyPositions, positions);
    return positions;
  }

  static Future<({String path, int modified, int size})?> _desktopFile(Book book, Map<String, String> mappings) async {
    try {
      final mapped = mapBookPath(book.url, mappings, manga: book.media.mediaType.isManga);
      if (mapped == null) return null;
      final file = File(mapped.path);
      if (!p.isWithin(await Directory(mapped.root).resolveSymbolicLinks(), await file.resolveSymbolicLinks())) return null;
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file) return null;
      // 漫画会在读取页序时打开原包，无需再打开一次。
      if (book.media.mediaType == BookMediaType.epubZip) {
        final handle = await file.open();
        await handle.close();
      }
      return (path: file.path, modified: stat.modified.microsecondsSinceEpoch, size: stat.size);
    } catch (_) {
      return null;
    }
  }

  static bool _sameFile(Book a, Book b) {
    if (a.fileHash.isNotEmpty && b.fileHash.isNotEmpty) return a.fileHash == b.fileHash;
    return a.sizeBytes == b.sizeBytes && a.fileLastModified == b.fileLastModified;
  }

  // 映射文件和下载副本可能是不同版本，只有文件和索引一致时才复用缓存。
  Future<_MappedBook?> _mappedBook(
    String id,
    Book? current,
    Book? downloaded, {
    bool allowManga = false,
  }) async {
    if (!isDesktop) return null;
    bool supported(Book book) =>
        book.media.mediaType == BookMediaType.epubZip || (allowManga && book.media.mediaType.isManga);
    if (current != null && !supported(current)) return null;
    final mappings = GlobalConstant.instance.bookPathMappings;
    if (mappings.isEmpty) return null;
    Map<String, dynamic>? data;
    try {
      data = await FileUtils.loadMetadataJson(id, _directKey);
    } on FormatException {
      await FileUtils.deleteMetadataJson(id, _directKey);
    }
    final saved = data == null ? null : Book.fromJson(data['book']);
    var book = current ?? saved ?? downloaded;
    if (book == null || !supported(book)) return null;
    // 从本地图书页进入时，传入的可能仍是旧下载副本。
    if (saved != null && downloaded != null && _sameFile(book, downloaded) &&
        !_sameFile(saved, downloaded) && !saved.lastModified.isBefore(book.lastModified)) {
      book = saved;
    }
    var file = await _desktopFile(book, mappings);
    if (file == null) return null;
    final sameVersion = saved != null && _sameFile(book, saved) && book.url == saved.url;
    if (sameVersion && file.path == data!['path'] &&
        file.size == book.sizeBytes && file.modified == data['modified']) {
      return (book: book, path: file.path, modified: file.modified, cache: data);
    }
    if (sameVersion || (current == null && file.size != book.sizeBytes)) {
      try {
        book = await _repo.getBook(id);
      } on DioException {
        return null;
      }
      if (!supported(book)) return null;
      file = await _desktopFile(book, mappings);
    }
    if (file == null || file.size != book.sizeBytes) return null;
    return (book: book, path: file.path, modified: file.modified, cache: null);
  }

  Future<void> _saveDirect(_MappedBook file, Map<String, dynamic> index) async {
    // 直读已可用，缓存写入失败不应导致重新下载原包。
    try {
      await FileUtils.saveMetadataJson(file.book.id, _directKey, {
        'book': file.book,
        'path': file.path,
        'modified': file.modified,
        ...index,
      });
    } on FileSystemException catch (e) {
      if (kDebugMode) debugPrint('保存直读索引失败: $e');
    }
  }

  Future<EpubIndex> ensureEpubIndex(
    Book book,
    EpubManifest manifest, {
    String? mappedPath,
    File? pending,
    Directory? indexDirectory,
    IndexProgress? progress,
  }) async {
    final path = pending?.path ?? mappedPath ?? await FileUtils.getEpubFilePath(book.id);
    final store = await OfflineIndex.ensure(
      id: book.id,
      path: path,
      kind: 'epub',
      destination: indexDirectory,
      revision: '${book.fileHash}:${manifest.metadata.modified.millisecondsSinceEpoch}',
      directKey: mappedPath == null ? null : _directKey,
      build: (dir) => EpubIndex.build(path, manifest, dir, progress),
    );
    return EpubIndex(store.directory.path, store.data);
  }

  Future<DirectEpub?> directEpub(String id, Book current) async {
    if (!isDesktop || GlobalConstant.instance.bookPathMappings.isEmpty) return null;
    final downloaded = await _validDownload(id, current.media.mediaType);
    final mapped = await _mappedBook(id, current, downloaded?.book);
    if (mapped == null) return null;
    return _readMappedEpub(mapped, downloaded);
  }

  Future<DirectEpub?> _readMappedEpub(_MappedBook file, _Download? downloaded, {IndexProgress? progress}) async {
    final book = file.book;
    final id = book.id;
    try {
      final cache = file.cache;
      final reuse = downloaded != null && _sameFile(book, downloaded.book) ? downloaded.epub : null;
      final manifest = cache != null
          ? EpubManifest.fromJson(cache['manifest'])
          : reuse?.manifest ?? await _repo.getBookManifest(id);
      if (manifest.readingOrder.isEmpty) throw StateError('图书没有可读章节');
      final positions = cache != null
          ? BookPositions.fromJson(cache['positions'])
          : reuse?.positions ?? await _repo.getBookPositions(id);
      final index = await ensureEpubIndex(book, manifest, mappedPath: file.path, progress: progress);
      if (cache == null) await _saveDirect(file, {'manifest': manifest, 'positions': positions});
      return (book: book, path: file.path, progress: EpubProgress(manifest, positions), index: index);
    } catch (_) {
      if (downloaded == null) rethrow;
      return null;
    }
  }

  Future<EpubReaderExtra?> _prepareEpub(
    Book book,
    bool incognito,
    String? chapterHref,
    DirectEpub? direct,
    ReadRecord? record,
    ReadBookmark? bookmark,
    bool Function() active, {
    ReadRecord? history,
    _EpubFiles? local,
  }) async {
    final progress = direct?.progress ?? EpubProgress(
      local?.manifest ?? await getManifest(book.id),
      local?.positions ?? await getPositions(book.id),
    );
    if (!active()) return null;
    final manifest = progress.manifest;
    if (manifest.readingOrder.isEmpty) throw StateError('图书没有可读章节');
    var initial = const EpubReaderIndex(chapter: 0, page: 0, totalPage: 0);
    if (bookmark != null) {
      final chapter = manifest.chapterForBookmark(
        bookmark.position,
        bookmark.positionName,
        bookmark.location?['href'],
      );
      if (chapter == null) {
        SmartDialog.showToast('未找到摘录原文，章节已变化或缺少定位信息');
        return null;
      }
      if (bookmark.location == null) SmartDialog.showToast('约在本章，历史摘录没有精确位置');
      initial = EpubReaderIndex(chapter: chapter, page: 0, totalPage: 0);
    } else if (chapterHref != null) {
      final chapter = manifest.chapterIndexForHref(chapterHref);
      if (chapter == -1) throw StateError('所选章节已不在当前目录中');
      initial = EpubReaderIndex(chapter: chapter, page: 0, totalPage: 0);
    } else if (history != null) {
      final target = progress.historyIndex(history);
      if (target == null) {
        SmartDialog.showToast('原书已变化，无法定位历史章节');
        return null;
      }
      initial = target;
    } else if (!incognito) {
      initial = progress.resume(record, book.readProgress)?.index ?? initial;
    }
    return EpubReaderExtra(
      book: book,
      epubPath: direct?.path ?? await FileUtils.getEpubFilePath(book.id),
      index: direct?.index ?? await ensureEpubIndex(book, manifest, progress: _rebuildProgress(book, active: active)),
      progress: progress,
      initialIndex: initial,
      initialBookmark: bookmark,
      fromHistory: history != null,
      initialAnchor: chapterHref == null ? '' : EpubManifest.anchorOf(chapterHref),
      incognito: incognito,
    );
  }

  // 由调用方在打开或更新图书结束时统一关闭浮层。
  IndexProgress _rebuildProgress(Book book, {bool Function()? active}) {
    late final progress = _bookProgress(book, rebuild: true);
    return (done, total) {
      if (active == null || active()) progress.index(done, total);
    };
  }

  ({IndexProgress receive, ValueChanged<String> prepare, IndexProgress index, VoidCallback save})
  _bookProgress(Book book, {bool updating = false, bool rebuild = false, BookDownload? task}) {
    final controller = SmartDialogController();
    final manga = book.media.mediaType.isManga;
    final download = updating ? '更新原书' : '下载原书';
    final indexing = manga ? '生成缩略图' : '整理正文与随书资料';
    var stage = rebuild ? indexing : download;
    var step = rebuild ? 2 : 1;
    int? percent;
    var detail = '';
    final inReader = ReaderWindow.loadingInReader;
    Widget progress(BuildContext context) => ActionLoadingView(
      stage,
      bookTitle: book.displayTitle,
      step: rebuild ? null : step,
      detail: detail,
      progress: percent,
    );
    if (task != null) {
      task.report(stage, percent, detail);
    } else if (inReader) {
      ReaderWindow.refreshProgress(progress);
    } else {
      SmartDialog.showLoading(controller: controller, builder: progress);
    }

    void update(int next, String message, [int done = 0, int total = 0]) {
      final value = total > 0 ? (done * 100 ~/ total).clamp(0, 100) : null;
      if (step == next && stage == message && percent == value) return;
      step = next;
      stage = message;
      percent = value;
      detail = switch (step) {
        1 when total > 0 => '${formatBytes(done)} / ${formatBytes(total)}',
        2 when total > 0 => '$done / $total ${manga ? '页' : '章'}',
        _ => '',
      };
      if (task != null) {
        task.report(stage, percent, detail);
      } else {
        inReader ? ReaderWindow.refreshProgress(progress) : controller.refresh();
      }
    }

    return (
      receive: (n, total) => update(1, download, n, total > 0 ? total : book.sizeBytes),
      prepare: (message) => update(2, message),
      index: (n, total) => update(2, indexing, n, total),
      save: () => update(3, '保存封面与图书信息'),
    );
  }

  MangaDirection cacheSeriesDirection(Series series) {
    final box = GlobalConstant.instance.commonBox;
    final key = 'mangaSeriesDirection/${GlobalConstant.instance.accountKey}/${series.id}';
    final direction = switch (series.metadata.readingDirection) {
      ReadingDirection.webtoon || ReadingDirection.vertical => MangaDirection.continuous,
      ReadingDirection.rightToLeft => MangaDirection.rightToLeft,
      _ => MangaDirection.leftToRight,
    };
    if (box.get(key) != direction.name) box.put(key, direction.name);
    return direction;
  }

  Future<MangaDirection> _seriesDirection(String id, {required bool offline}) async {
    final prefs = GlobalConstant.instance;
    final cached = prefs.commonBox.get('mangaSeriesDirection/${prefs.accountKey}/$id');
    if (cached != null) return MangaDirection.values.byName(cached);
    if (offline) return MangaDirection.leftToRight;
    try {
      return cacheSeriesDirection(await _repo.getSeries(id));
    } catch (_) {
      return MangaDirection.leftToRight;
    }
  }

  Future<MangaPages?> _localManga(Book book, _Download? copy, _MappedBook? mapped, bool Function() active) async {
    final id = book.id;
    if (mapped != null) {
      try {
        final cache = mapped.cache;
        final pages = cache != null
            ? [for (final page in cache['pages']) BookPageInfo.fromJson(page)]
            : copy != null && _sameFile(book, copy.book) ? copy.pages! : await _repo.getBookPages(id);
        final direct = await MangaPages.local(
          mapped.path,
          pages,
          id: id,
          revision: book.fileHash,
          directKey: _directKey,
          progress: _rebuildProgress(book),
        );
        if (cache == null) await _saveDirect(mapped, {'pages': pages});
        return direct;
      } catch (_) {
        // 映射不可用时仍可读已下载的版本。
      }
    }

    final path = await FileUtils.getMangaFilePath(id);
    if (!active()) return null;
    final pages = copy?.pages ?? await _repo.getBookPages(id);
    if (pages.isEmpty) throw StateError('漫画没有可读页面');
    if (!active()) return null;
    if (copy == null) await _downloadManga(book, path, pages);
    if (!active()) return null;
    return MangaPages.local(path, pages, id: id, revision: copy?.book.fileHash ?? book.fileHash, progress: _rebuildProgress(book, active: active));
  }

  Future<_Download?> _validDownload(String id, BookMediaType? type) async {
    try {
      final book = await getLocalBook(id);
      if (book == null || book.id != id || (type != null && book.media.mediaType.isManga != type.isManga)) return null;
      if (book.media.mediaType.isManga) {
        final data = await FileUtils.loadMetadataJson(id, _keyPages);
        if (data == null) return null;
        final pages = [for (final page in data['pages']) BookPageInfo.fromJson(page)];
        if (pages.isEmpty || pages.length != book.media.pagesCount || pages.any((page) => page.fileName.isEmpty)) return null;
        return (book: book, pages: pages, epub: null);
      }
      if (book.media.mediaType != BookMediaType.epubZip) return null;
      final manifest = await getLocalManifest(id);
      if (manifest == null || manifest.readingOrder.isEmpty) return null;
      final positions = await getLocalPositions(id);
      if (positions == null) return null;
      return (book: book, pages: null, epub: (manifest: manifest, positions: positions));
    } catch (error) {
      if (kDebugMode) debugPrint('离线副本检查失败 $id: $error');
      return null;
    }
  }

  Future<DownloadState> downloadState(Book remote) async {
    final type = remote.media.mediaType;
    if (!await FileUtils.downloadFile(remote.id, manga: type.isManga).exists()) return DownloadState.missing;
    final copy = await _validDownload(remote.id, type);
    if (copy == null) return DownloadState.repair;
    return _sameFile(copy.book, remote) ? DownloadState.current : DownloadState.update;
  }

  // 主动下载始终落到下载目录，不使用映射文件，也不启动阅读会话。
  Future<void> downloadBook(Book book, BookDownload task) async {
    if (!book.canDownload) throw UnsupportedError('不支持下载');
    final state = await downloadState(book);
    if (state == DownloadState.current) return;
    final updating = state == DownloadState.update;
    if (book.media.mediaType == BookMediaType.epubZip) {
      await downloadEpub(book, task: task, updating: updating);
    } else {
      final pages = await _repo.getBookPages(book.id, cancelToken: task.cancel);
      if (pages.isEmpty) throw StateError('漫画没有可读页面');
      final path = await FileUtils.getMangaFilePath(book.id);
      await _downloadManga(book, path, pages, updating: updating, task: task);
    }
  }

  Future<void> _downloadManga(
    Book book,
    String path,
    List<BookPageInfo> pages, {
    bool updating = false,
    BookDownload? task,
  }) async {
    final id = book.id;
    final progress = _bookProgress(book, updating: updating, task: task);
    final file = File('$path.part');
    try {
      await _repo.downloadManga(id, file.path, progress.receive, cancelToken: task?.cancel);
      if (await file.length() != book.sizeBytes) throw const FormatException('漫画原包大小不匹配');
      await FileUtils.commitDownload(id, path, {
        _keyPages: {'pages': pages},
        _keyBook: book.withReadProgress(null),
      }, buildIndex: (dir) async {
        final manga = await MangaPages.local(file.path, pages, id: id, revision: book.fileHash,
            indexDirectory: dir, progress: progress.index);
        manga.close();
      });
      downloadRevision.value++;
      progress.save();
      await _downloadCover(id, refresh: updating || task != null, cancelToken: task?.cancel);
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  Future<bool> downloadEpub(Book book, {bool updating = false, bool Function()? active, BookDownload? task}) async {
    final bookId = book.id;
    final progress = _bookProgress(book, updating: updating, task: task);
    try {
      final data = await _repo.downloadBookFile(bookId, onReceiveProgress: progress.receive, cancelToken: task?.cancel);
      if (data.length != book.sizeBytes) throw const FormatException('EPUB 原包大小不匹配');
      progress.prepare('获取目录');
      final manifest = await _repo.getBookManifest(bookId, cancelToken: task?.cancel);
      if (manifest.readingOrder.isEmpty) throw StateError('图书没有可读章节');
      progress.prepare('获取阅读位置');
      final positions = await _repo.getBookPositions(bookId, cancelToken: task?.cancel);

      progress.index(0, manifest.readingOrder.length);
      final path = await FileUtils.getEpubFilePath(bookId);
      final pending = File('$path.part');
      try {
        await pending.writeAsBytes(data);
        await FileUtils.commitDownload(bookId, path, {
          _keyPositions: positions,
          _keyManifest: manifest,
          _keyBook: book.withReadProgress(null),
        }, buildIndex: (dir) => ensureEpubIndex(book, manifest, pending: pending, indexDirectory: dir, progress: progress.index));
      } finally {
        if (await pending.exists()) await pending.delete();
      }
      _manifestCache[bookId] = manifest;
      downloadRevision.value++;
      progress.save();
      await _downloadCover(bookId, refresh: updating || task != null, cancelToken: task?.cancel);
      return true;
    } catch (e) {
      if (task != null) rethrow;
      if (active != null && !active()) return false;
      if (kDebugMode) debugPrint('下载图书失败: $e');
      if (ReaderWindow.loadingInReader) {
        ReaderWindow.notice('下载图书失败，请重试', type: NotifyType.error);
      } else {
        SmartDialog.showNotify(msg: '下载图书失败，请重试', notifyType: NotifyType.error);
      }
      return false;
    }
  }

  Future<void> _downloadCover(String bookId, {required bool refresh, CancelToken? cancelToken}) async {
    if (cancelToken?.isCancelled == true) return;
    try {
      if (refresh) await _clearCoverCache(bookId);
      if (refresh || cancelToken != null) {
        // 可取消的封面请求不放入共享缓存，取消时保留已经保存的原包。
        await _loadCoverPath(bookId, refresh: refresh, cancelToken: cancelToken);
      } else {
        await getCoverPath(bookId);
      }
    } catch (_) {
      // 封面不可用不影响图书下载。
    }
  }

  Future<Book?> getLocalBook(String bookId) async {
    final bookData = await FileUtils.loadMetadataJson(bookId, _keyBook);
    if (bookData == null) return null;
    // 下载目录由各账号共用，旧副本中的进度也不能用于续读。
    bookData.remove('readProgress');
    final book = Book.fromJson(bookData);
    final file = FileUtils.downloadFile(bookId, manga: book.media.mediaType.isManga);
    if (!await file.exists() || await file.length() != book.sizeBytes) return null;
    return book;
  }

  Future<void> deleteBookCache(String bookId) async {
    await deleteLocalBook(bookId);
    await FileUtils.deleteMetadataJson(bookId, _directKey);
    await FileUtils.deleteIndex(bookId, _directKey);
  }

  // 删除下载副本时保留账号专属的映射索引，仍可从阅读记录离线直读。
  Future<void> deleteLocalBook(String bookId) async {
    final dir = await FileUtils.getBookLocalDirectory(bookId);
    await Directory(dir).delete(recursive: true);
    downloadRevision.value++;
    await FileUtils.deleteIndex(bookId);
    await FileUtils.deleteMetadataJson(bookId, _keyBook);
    await FileUtils.deleteMetadataJson(bookId, _keyPages);
    await FileUtils.deleteMetadataJson(bookId, _keyManifest);
    await FileUtils.deleteMetadataJson(bookId, _keyPositions);
    await FileUtils.deleteCoverFromMetaData(bookId);
    _manifestCache.remove(bookId);
    await _clearCoverCache(bookId);
  }

  Future<void> _clearCoverCache(String bookId) async {
    _coverCache.remove(bookId);
    final coverUrl = getCoverUrl(bookId);
    await GlobalConstant.instance.clearThumbnailFailure(coverUrl);
    await clearDiskCachedImage(coverUrl);
    await ExtendedNetworkImageProvider(coverUrl, cache: true).evict();
  }
}
