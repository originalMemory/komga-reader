import 'package:komga_reader/common/db/drift_db.dart' show ReadRecord, ReadingTime;
import 'package:komga_reader/common/model/book.dart' show ReadProgress;
import 'package:komga_reader/read/models/epub_reader_index.dart';

/// 同秒保留本地位置。
/// Komga 已读或位置无效时，不用它覆盖已有的阅读记录。
int? preferredKomgaIndex(ReadRecord? record, ReadProgress? remote, int count) {
  if (remote == null || remote.completed || remote.page < 1 || remote.page > count) return null;
  if (record != null && remote.readDate.difference(record.endAt).inSeconds < 1) {
    return null;
  }
  return remote.page - 1;
}

// 漫画的 chapter 为原页号。翻页模式为 0/1，滚动模式以万分之一图高记录位置，最后一格表示已到底。
const mangaScrollSteps = 10000;

extension MangaPosition on EpubReaderIndex {
  double? get scrollFraction => totalPage == mangaScrollSteps + 1 ? page / mangaScrollSteps : null;
}

({int index, double? offset, double progress, DateTime date})? mangaPosition(ReadRecord? record, ReadProgress? remote, int count) {
  if (count <= 0) return null;
  final preferred = preferredKomgaIndex(record, remote, count);
  final stored = record == null ? null : EpubReaderIndex.fromStored(record.endPosition);
  final index = preferred ?? stored?.chapter.clamp(0, count - 1);
  if (index == null) return null;
  // Komga 只记录原页码，同页回报不能抹掉图内位置。
  final offset = preferred == null || preferred == stored?.chapter ? stored?.scrollFraction : null;
  return (
    index: index,
    offset: offset,
    // 远端只标记正在读最后一页时，按该页起点展示，不能推断已读完。
    progress: (index + (offset ?? (preferred == count - 1 ? 0 : 1))) / count,
    date: preferred == null ? record!.endAt : remote!.readDate,
  );
}
