import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/file_utils.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/browse/models/book_page_vo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/komga_progress_reporter.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
part 'book_state.dart';

class BookCubit extends Cubit<BookState> {
  Book? book;
  Series? series;
  String? readListId;
  final KomgaRepo _repo = KomgaRepo();
  late final StreamSubscription<BookPageDisposedEvent> _reading;
  late final StreamSubscription<ReaderContinuedEvent> _continuation;
  ReaderContinuedEvent? _continued;

  BookCubit({required this.book, required this.series, this.readListId})
    : super(BookLoaded(vo: BookPageVO.fromBookAndSeries(book, series))) {
    _reading = EventUtil.listen<BookPageDisposedEvent>(onData: _onBookPageDisposed);
    _continuation = EventUtil.listen<ReaderContinuedEvent>(
      onData: (event) {
        if (event.fromId == (_continued?.toId ?? book?.id)) _continued = event;
      },
    );
  }

  final BookAgent _bookAgent = BookAgent.instance;
  ReadRecord? _readRecord;
  EpubManifest? _manifest;
  String? _readListContextName;
  Book? _nextBook;
  Book? _previousBook;

  @override
  Future<void> close() async {
    _reading.cancel();
    _continuation.cancel();
    return super.close();
  }

  Future<void> _onBookPageDisposed(BookPageDisposedEvent event) async {
    final id = event.bookId;
    if (id != book?.id && id != _continued?.toId && id != _previousBook?.id && id != _nextBook?.id) return;
    try {
      // 离线时沿用已打开的图书信息，继续从本机记录刷新阅读位置。
      final updated = await event.updatedBook.onError<DioException>(
        (_, _) => event.book,
        test: (error) => error.response == null,
      );
      if (isClosed) return;
      // 迟到的进度可以更新相邻书缓存，只有阅读器明确续读才能改变当前图书。
      if (id == _continued?.toId) {
        final list = _continued!.readList;
        readListId = list?.id;
        _readListContextName = list?.name;
        _setBook(updated);
      } else if (id == book?.id) {
        book = updated;
        await _loadLocalData();
      } else if (id == _previousBook?.id || id == _nextBook?.id) {
        if (id == _previousBook?.id) _previousBook = updated;
        if (id == _nextBook?.id) _nextBook = updated;
        _updateUI();
      }
    } catch (e) {
      if (isClosed || id != (_continued?.toId ?? book?.id)) return;
      SmartDialog.showNotify(msg: '刷新图书信息失败', notifyType: NotifyType.error);
    }
  }

  void updateSeries(Series updated) {
    if (isClosed || (book?.seriesId ?? series?.id) != updated.id) return;
    series = updated;
    if (book?.media.mediaType.isPaged == true) _bookAgent.cacheSeriesDirection(updated);
    _updateUI();
  }

  void switchBook(Book target, {required bool forward}) {
    final neighbor = forward ? _nextBook : _previousBook;
    if (neighbor == null || target.id != neighbor.id) return;
    _setBook(neighbor, forward: forward);
  }

  // 连续切换时，刚离开的书就是反方向的相邻书。阅读器退出可能跨多卷，此时重新查询两侧。
  void _setBook(Book target, {bool? forward}) {
    _continued = null;
    _previousBook = forward == true ? book : null;
    _nextBook = forward == false ? book : null;
    if (series?.id != target.seriesId) series = null;
    book = target;
    _readRecord = null;
    _manifest = null;
    _updateUI();
    _loadAfterBook();
    if (series == null) _loadSeries();
  }

  Future load() async {
    if (book == null) {
      await _loadBook();
    } else {
      _loadAfterBook();
      if (series == null) await _loadSeries();
    }
  }

  void _loadAfterBook() {
    final currentSeries = series;
    if (currentSeries != null && book?.media.mediaType.isPaged == true) _bookAgent.cacheSeriesDirection(currentSeries);
    _loadLocalData();
    loadMetaData();
    if (readListId != null && _readListContextName == null) _loadReadListContextName(readListId!);
    _checkBookIdUpdate();
    _checkAdjacentBooks();
  }

  Future<void> _loadLocalData() async {
    final bookId = book?.id;
    if (bookId == null) return;
    final record = await DriftDB.instance.readRecordDao.getLastRecord(bookId: bookId);
    if (isClosed || book?.id != bookId) return;
    _readRecord = record;
    _updateUI();
  }

  // 从本地图书进入时，传入的书目可能是旧下载快照。
  Future<void> _refreshDownloaded(Book current) async {
    try {
      final latest = await _repo.getBook(current.id);
      if (isClosed || book != current || latest == current) return;
      book = latest;
      _updateUI();
      _bookAgent.downloadRevision.value++;
    } on DioException {
      // 离线时保留本地书目。
    }
  }

  Future<void> loadMetaData() async {
    final current = book;
    if (current == null || !current.canDownload) return;
    if (current.media.mediaType.isManga) {
      if (FileUtils.hasDownload(current.id, manga: true)) await _refreshDownloaded(current);
      return;
    }
    try {
      final direct = await _bookAgent.directEpub(current.id, current);
      final manifest = direct?.progress.manifest ?? await _bookAgent.getManifest(current.id);
      if (isClosed || book?.id != current.id) return;
      if (direct != null) book = direct.book;
      _manifest = manifest;
      _updateUI();
      final downloaded = await _bookAgent.getLocalBook(current.id);
      if (downloaded != null && direct == null) {
        await _bookAgent.ensureEpubIndex(downloaded, manifest);
        await _refreshDownloaded(current);
      }
    } catch (_) {
      if (isClosed || book?.id != current.id) return;
      SmartDialog.showNotify(msg: '加载图书目录失败', notifyType: NotifyType.error);
    }
  }

  /// 从阅读列表点进本书时拉取列表名称，供顶栏展示。
  Future<void> _loadReadListContextName(String id) async {
    try {
      final rl = await _repo.getReadList(id);
      if (isClosed || readListId != id) return;
      _readListContextName = rl.name;
      _updateUI();
    } catch (_) {
      // 列表名称不可用时沿用图书标题。
    }
  }

  Future<void> _loadSeries() async {
    final id = book?.seriesId;
    if (id == null) return;
    try {
      updateSeries(await _repo.getSeries(id));
    } catch (error) {
      if (isClosed || book?.seriesId != id) return;
      if (error is DioException && error.response == null && book != null) return;
      SmartDialog.showNotify(msg: '获取系列信息失败', notifyType: NotifyType.error);
    }
  }

  Future<void> _loadBook() async {
    try {
      final bookList = await _repo.getBooksBySeriesId(seriesId: series?.id ?? '', page: 0, size: 1);
      if (isClosed || book != null) return;
      book = bookList.content.firstOrNull;
      _loadAfterBook();
      _updateUI();
    } catch (e) {
      if (kDebugMode) debugPrint('加载图书失败: $e');
    }
  }

  void _updateUI() {
    if (isClosed) return;
    emit(
      BookLoaded(
        vo: BookPageVO.fromBookAndSeries(book, series),
        readRecord: _readRecord,
        manifest: _manifest,
        readListContextName: _readListContextName,
        nextBook: _nextBook,
        previousBook: _previousBook,
      ),
    );
  }

  Future<void> markAsUnread() => _setRead(false);

  Future<void> markAsRead() => _setRead(true);

  Future<void> _setRead(bool read) async {
    final current = book;
    if (current == null) return;
    final label = read ? '已读' : '未读';
    try {
      SmartDialog.showLoading(msg: '处理中...');
      await KomgaProgressReporter.manualSetRead(current.id, read);
      final event = BookPageDisposedEvent(current);
      EventUtil.fire(event);
      final (updatedBook, updatedSeries) = await (event.updatedBook, event.updatedSeries).wait;
      if (isClosed || book?.id != current.id) return;
      book = updatedBook;
      updateSeries(updatedSeries);
      SmartDialog.showNotify(msg: '已标为$label', notifyType: NotifyType.success);
    } catch (e) {
      SmartDialog.showNotify(msg: '标记$label失败', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  void _checkAdjacentBooks() {
    final current = book;
    if (current == null || (current.oneshot && readListId == null)) return;
    if (_nextBook == null) _loadNeighbor(current.id, forward: true);
    if (_previousBook == null) _loadNeighbor(current.id, forward: false);
  }

  Future<void> _loadNeighbor(String id, {required bool forward}) async {
    try {
      final list = readListId;
      final result = await _repo.getAdjacentBook(id, forward: forward, readListId: list);
      if (isClosed || book?.id != id || readListId != list || result == null) return;
      if (forward) {
        _nextBook = result;
      } else {
        _previousBook = result;
      }
      _updateUI();
    } catch (_) {
      // 相邻图书不可用时不显示切换入口。
    }
  }

  /// 检查是否需要更新 bookId
  Future<void> _checkBookIdUpdate() async {
    try {
      final curBook = book;
      if (curBook == null) return;
      final previous = await DriftDB.instance.bookInfoDao.findPrevious(curBook);
      if (previous == null || isClosed || book?.id != curBook.id) return;
      emit(BookNeedUpdateId(oldBookId: previous.bookId, newBookId: curBook.id));
    } catch (e) {
      if (kDebugMode) debugPrint('检查 bookId 更新失败: $e');
    }
  }

  /// 更新 bookId
  Future<void> updateBookId({required String oldBookId, required String newBookId}) async {
    try {
      SmartDialog.showLoading(msg: '更新中...');
      await DriftDB.instance.updateBookId(oldBookId, newBookId);
      await _bookAgent.deleteBookCache(oldBookId);

      SmartDialog.showNotify(msg: '已更新本地图书信息', notifyType: NotifyType.success);
      load();
    } catch (e) {
      SmartDialog.showNotify(msg: '更新图书信息失败', notifyType: NotifyType.error);
      if (kDebugMode) debugPrint('更新 bookId 失败: $e');
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }
}
