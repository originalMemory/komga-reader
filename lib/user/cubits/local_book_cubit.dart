import 'dart:async';
import 'dart:io';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/file_utils.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/read/models/epub_progress.dart';
import 'package:komga_reader/read/models/reading_progress.dart';
import 'package:komga_reader/browse/views/common_card.dart';

part 'local_book_state.dart';

/// @author wuhb
/// @createdOn 2025/12/04
/// 本地图书 cubit
class LocalBookCubit extends Cubit<LocalBookLoaded> {
  final BookAgent _bookAgent = BookAgent.instance;

  late final StreamSubscription<BookPageDisposedEvent> _reading;

  final Map<String, ReadProgress>? cachedProgress;

  LocalBookCubit({this.cachedProgress}) : super(LocalBookLoaded(sort: cachedProgress == null ? LocalSort.title : LocalSort.recent)) {
    _reading = EventUtil.listen<BookPageDisposedEvent>(
      onData: (event) async {
        if (event.progress == null) return;
        final latest = await DriftDB.instance.readRecordDao.getLastRecord(bookId: event.bookId);
        if (isClosed) return;
        final i = state.books.indexWhere((item) => item.card.id == event.bookId);
        if (i < 0) return;
        final books = [...state.books];
        final item = books[i];
        final card = CommonCardVo.fromBookCover(
          item.card.data as Book,
          item.card.thumbVo.url,
          progress: event.progress,
        );
        books[i] = (
          card: card,
          bytes: item.bytes,
          downloadedAt: item.downloadedAt,
          lastRead: latest?.endAt.millisecondsSinceEpoch ?? 0,
        );
        emit(state.copyWith(books: books));
      },
    );
  }

  @override
  Future<void> close() async {
    await _reading.cancel();
    return super.close();
  }

  void filter(LocalFormat format) => emit(state.copyWith(format: format));
  void sort(LocalSort sort) => emit(state.copyWith(sort: sort));

  Future<void> deleteBooks(Iterable<String> bookIds) async {
    try {
      for (final bookId in bookIds) {
        await _bookAgent.deleteLocalBook(bookId);
      }
    } finally {
      if (!isClosed) await load();
    }
  }

  Future<IndicatorResult> load() async {
    if (isClosed) return IndicatorResult.none;
    try {
      final localDir = Directory(await FileUtils.getLocalDirectory());
      final bookDirs = localDir.listSync().whereType<Directory>().toList();
      if (bookDirs.isEmpty) {
        emit(state.copyWith(books: []));
        return IndicatorResult.success;
      }
      final offline = cachedProgress != null;
      if (!offline) _bookAgent.retryFailedCovers();
      final records = await DriftDB.instance.readRecordDao.latestByBook();
      final books = <LocalBook>[];
      var result = IndicatorResult.success;

      for (final bookDir in bookDirs) {
        final bookId = bookDir.path.split(Platform.pathSeparator).last;

        try {
          final book = await _bookAgent.getLocalBook(bookId);
          if (book == null) continue;
          final manga = book.media.mediaType.isManga;
          final coverPath = offline
              ? await FileUtils.getCoverFromMetaData(bookId) ?? GlobalConstant.defaultThumbnailUrl
              : await _bookAgent.getCoverPath(bookId);
          double? progress;
          final latest = records[bookId];
          final remote = cachedProgress?[bookId];
          DateTime? lastRead;
          if (manga) {
            final page = mangaPosition(latest, remote, book.media.pagesCount);
            if (page != null) {
              progress = page.progress;
              lastRead = page.date;
            }
          } else if ((latest != null || remote != null) && book.media.mediaType == BookMediaType.epubZip) {
            final manifest = await _bookAgent.getLocalManifest(bookId);
            final positions = await _bookAgent.getLocalPositions(bookId);
            if (manifest != null && manifest.readingOrder.isNotEmpty && positions != null) {
              final tracker = EpubProgress(manifest, positions);
              final position = tracker.resume(latest, remote);
              if (position != null) {
                progress = tracker.fraction(position.index);
                lastRead = position.date;
              }
            }
          }
          final copy = remote != null && lastRead != null ? book.withReadProgress(remote) : book;
          final card = CommonCardVo.fromBookCover(copy, coverPath, progress: progress);
          final path = manga ? await FileUtils.getMangaFilePath(bookId) : await FileUtils.getEpubFilePath(bookId);
          final file = await File(path).stat();
          if (file.type != FileSystemEntityType.file) continue;
          books.add((
            card: card,
            bytes: file.size,
            downloadedAt: file.modified.millisecondsSinceEpoch,
            lastRead: lastRead?.millisecondsSinceEpoch ?? 0,
          ));
        } catch (_) {
          result = IndicatorResult.fail;
        }
      }

      if (isClosed) return IndicatorResult.none;
      emit(state.copyWith(books: books));
      return result;
    } catch (e) {
      if (kDebugMode) debugPrint('加载本地图书失败: $e');
      return IndicatorResult.fail;
    }
  }
}
