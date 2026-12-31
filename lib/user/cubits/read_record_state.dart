part of 'read_record_cubit.dart';

class ReadRecordLoaded extends CommonLoaded {
  final List<ReadRecordItem> records;
  final bool hasMore;

  ReadRecordLoaded({required this.records, required this.hasMore});

  @override
  List<Object?> get props => [records, hasMore];
}

class ReadRecordItem extends Equatable {
  final ReadRecord first;
  final ReadRecord last;
  final String title;
  final bool firstOfDay;
  final int durationMicros;
  final int readCount;
  final int sessions;

  const ReadRecordItem._(
    this.first,
    this.last,
    this.title,
    this.firstOfDay,
    this.durationMicros,
    this.readCount,
    this.sessions,
  );

  int get id => last.id;
  String get bookId => first.bookId;
  DateTime get startAt => first.startAt;
  DateTime get endAt => last.endAt;
  int get durationSeconds => (durationMicros / Duration.microsecondsPerSecond).round();
  ReadCountType get countType => first.countType;
  bool get daily => first.isDaily;

  String _position(String stored, String? name) {
    final index = EpubReaderIndex.fromStored(stored).chapter;
    return countType == ReadCountType.word ? name ?? '第 ${index + 1} 章' : '第 ${index + 1} 页';
  }

  String get positions => daily
      ? '历史日汇总'
      : {
          _position(first.startPosition, first.startPositionName),
          _position(last.endPosition, last.endPositionName),
        }.join(' → ');

  String get time {
    if (daily) return '日汇总';
    String clock(DateTime date) => '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    final day = DateUtils.isSameDay(startAt, endAt)
        ? ''
        : DateUtils.isSameDay(DateUtils.addDaysToDate(startAt, 1), endAt)
        ? '次日 '
        : '${endAt.month}月${endAt.day}日 ';
    return '${clock(startAt)} – $day${clock(endAt)}';
  }

  static bool _continuous(ReadRecord earlier, ReadRecord later) {
    final end = EpubReaderIndex.tryFromStored(earlier.endPosition);
    final start = EpubReaderIndex.tryFromStored(later.startPosition);
    if (end == null || start == null || end.chapter != start.chapter) return false;
    if (earlier.countType == ReadCountType.page) return true;
    if (end.textOffset != null && start.textOffset != null) return end.textOffset == start.textOffset;
    if (end.webOffset != null && start.webOffset != null) return end.webOffset == start.webOffset;
    if (end.textOffset != null && start.webOffset != null || end.webOffset != null && start.textOffset != null) return false;
    return end.page == start.page && end.totalPage == start.totalPage;
  }

  // 记录按时间倒序追加，跨分页也只检查前一项。空档不计入阅读时长。
  static void append(List<ReadRecordItem> items, ReadRecord record, String title, {bool adjacent = true}) {
    final newer = items.lastOrNull;
    final sameDay = DateUtils.isSameDay(newer?.startAt, record.startAt);
    final gap = newer?.startAt.difference(record.endAt);
    final merge =
        adjacent &&
        sameDay &&
        newer != null &&
        !newer.daily &&
        !record.isDaily &&
        newer.bookId == record.bookId &&
        newer.countType == record.countType &&
        !gap!.isNegative &&
        gap <= const Duration(minutes: 5) &&
        _continuous(record, newer.first);
    final next = merge ? items.removeLast() : null;
    items.add(
      ReadRecordItem._(
        record,
        next?.last ?? record,
        title,
        next?.firstOfDay ?? !sameDay,
        record.durationMicros + (next?.durationMicros ?? 0),
        record.readCount + (next?.readCount ?? 0),
        record.isDaily ? 0 : (next?.sessions ?? 0) + 1,
      ),
    );
  }

  @override
  List<Object?> get props => [first, last, title, firstOfDay, durationMicros, readCount, sessions];
}
