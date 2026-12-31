import 'dart:math' show min;

import 'package:komga_reader/common/db/drift_db.dart' show ReadRecord, ReadingTime, ReadCountType;
import 'package:komga_reader/common/model/book.dart' show ReadProgress;
import 'package:komga_reader/common/model/book_positions.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/models/reading_progress.dart';

/// Komga 的定位点按资源连续排列，阅读器以实际排版后的一屏为一页。
class EpubProgress {
  final EpubManifest manifest;
  final List<Position> _positions;
  final _ranges = <String, ({int first, int count})>{};
  late final _bounds = _chapterBounds();
  // Komga 会将 99% 及以上标为已读。末页由阅读器单独确认。
  late final _lastUnread = _positions.lastIndexWhere((p) => p.locations.totalProgression < .99);

  EpubProgress(this.manifest, BookPositions positions) : _positions = positions.positions {
    for (var i = 0; i < _positions.length;) {
      final first = i;
      final path = _positions[i++].href;
      while (i < _positions.length && _positions[i].href == path) {
        i++;
      }
      _ranges[path] = (first: first, count: i - first);
    }
  }

  List<double> _chapterBounds() {
    final chapters = manifest.readingOrder;
    final bounds = List.filled(chapters.length + 1, 0.0);
    var previous = 0;
    for (var i = 0; i <= chapters.length; i++) {
      var end = 1.0;
      if (i < chapters.length) {
        final range = _ranges[chapters[i].resourcePath];
        if (range == null) continue;
        end = range.first == 0 ? 0.0 : _positions[range.first - 1].locations.totalProgression;
      }
      // 缺少定位的章节平分相邻边界之间的区间。
      final start = bounds[previous];
      for (var j = previous + 1; j < i; j++) {
        bounds[j] = start + (end - start) * (j - previous) / (i - previous);
      }
      bounds[i] = end;
      previous = i;
    }
    return bounds;
  }

  double fraction(EpubReaderIndex index) {
    final start = _bounds[index.chapter];
    if (index.totalPage <= 0) return start;
    final end = _bounds[index.chapter + 1];
    return start + (end - start) * ((index.page + 1) / index.totalPage);
  }

  Position? locator(EpubReaderIndex index) {
    if (index.totalPage <= 0) return null;
    final range = _ranges[manifest.readingOrder[index.chapter].resourcePath];
    if (range == null) return null;
    final i = min(range.first + index.pageFor(range.count), _lastUnread);
    return i < range.first ? null : _positions[i];
  }

  EpubReaderIndex? historyIndex(ReadRecord record) {
    if (record.countType != ReadCountType.word) return null;
    final index = EpubReaderIndex.tryFromStored(record.endPosition);
    if (index == null) return null;
    final name = record.endPositionName;
    final chapter = manifest.chapterForBookmark(index.chapter, name, null);
    if (chapter == null || (name != null && name.isNotEmpty && manifest.chapterTitle(chapter) != name)) return null;
    if (index.totalPage != EpubReaderIndex.noStoredPagination && index.page >= index.totalPage) return null;
    return EpubReaderIndex(
      chapter: chapter,
      page: index.page < 0 ? 0 : index.page,
      totalPage: index.totalPage < 0 ? 0 : index.totalPage,
      textOffset: index.textOffset,
      webOffset: index.webOffset,
    );
  }

  ({EpubReaderIndex index, DateTime date})? resume(ReadRecord? record, ReadProgress? remote) {
    final remoteIndex = preferredKomgaIndex(record, remote, _positions.length);
    if (remoteIndex != null) {
      final index = _fromKomga(remoteIndex);
      if (index != null) return (index: index, date: remote!.readDate);
    }
    if (record == null) return null;
    final index = EpubReaderIndex.fromStored(record.endPosition);
    return (
      index: EpubReaderIndex(
        chapter: index.chapter.clamp(0, manifest.readingOrder.length - 1),
        page: index.totalPage > 0 ? index.page.clamp(0, index.totalPage - 1) : 0,
        totalPage: index.totalPage < 0 ? 0 : index.totalPage,
        textOffset: index.textOffset,
        webOffset: index.webOffset,
      ),
      date: record.endAt,
    );
  }

  EpubReaderIndex? _fromKomga(int i) {
    final path = _positions[i].href;
    final chapter = manifest.readingOrder.indexWhere((link) => link.resourcePath == path);
    if (chapter < 0) return null;
    final range = _ranges[path]!;
    return EpubReaderIndex(chapter: chapter, page: i - range.first, totalPage: range.count);
  }
}
