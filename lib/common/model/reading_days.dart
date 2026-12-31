import 'dart:convert';

typedef DailyBook = ({String bookId, int durationSeconds});
typedef ReadingInterval = ({
  String bookId,
  DateTime start,
  DateTime end,
  bool countsPages,
  int count,
  int? dailyDurationMicros,
});
typedef ReadingDays = Map<DateTime, List<DailyBook>>;

/// 只保存当月每天各书的阅读秒数，跨午夜的记录按本地日期拆分。
String encodeReadingMonth(Iterable<ReadingInterval> records, DateTime start, DateTime end) {
  final days = <String, Map<String, int>>{};
  for (final record in records) {
    if (record.dailyDurationMicros case final duration?) {
      if (!record.start.isBefore(start) && record.start.isBefore(end)) {
        final books = days.putIfAbsent(record.start.day.toString(), () => {});
        books[record.bookId] = (books[record.bookId] ?? 0) + duration;
      }
      continue;
    }
    var cursor = record.start.isBefore(start) ? start : record.start;
    final until = record.end.isAfter(end) ? end : record.end;
    while (cursor.isBefore(until)) {
      final midnight = DateTime(cursor.year, cursor.month, cursor.day + 1);
      final stop = until.isBefore(midnight) ? until : midnight;
      final books = days.putIfAbsent(cursor.day.toString(), () => {});
      books[record.bookId] = (books[record.bookId] ?? 0) + stop.difference(cursor).inMicroseconds;
      cursor = stop;
    }
  }
  return jsonEncode(
    days.map(
      (day, books) => MapEntry(day, books.map((id, micros) => MapEntry(id, (micros / Duration.microsecondsPerSecond).round()))),
    ),
  );
}

ReadingDays decodeReadingMonth(DateTime month, String summary) {
  final days = jsonDecode(summary) as Map<String, dynamic>;
  return days.map((day, data) {
    final date = DateTime(month.year, month.month, int.parse(day));
    final books = (data as Map<String, dynamic>).cast<String, int>();
    final items = [for (final entry in books.entries) (bookId: entry.key, durationSeconds: entry.value)];
    items.sort((a, b) => b.durationSeconds.compareTo(a.durationSeconds));
    return MapEntry(date, items);
  });
}

class ReadingTotals {
  int micros = 0;
  int get seconds => (micros / Duration.microsecondsPerSecond).round();
  int words = 0;
  int pages = 0;

  String volume({bool showFormat = false, String empty = '暂无计数'}) {
    if (words == 0 && pages == 0) return empty;
    final text = words >= 10000 ? '${(words / 10000).toStringAsFixed(1)} 万字' : '$words 字';
    return [
      if (words > 0) '${showFormat ? 'EPUB ' : ''}约 $text',
      if (pages > 0) '${showFormat ? '漫画 ' : ''}约 $pages 页',
    ].join('  ·  ');
  }
}

class ReadingSpeed {
  double _count = 0;
  int _micros = 0;

  void add(ReadingInterval record, DateTime? start, DateTime end) {
    if (record.dailyDurationMicros != null) return;
    final duration = record.end.difference(record.start).inMicroseconds;
    if (record.count <= 0 || duration <= 0) return;
    final from = start != null && record.start.isBefore(start) ? start : record.start;
    final until = record.end.isAfter(end) ? end : record.end;
    final micros = until.difference(from).inMicroseconds;
    _micros += micros;
    _count += record.count * micros / duration;
  }

  double? get perMinute =>
      _micros >= 600 * Duration.microsecondsPerSecond ? _count * Duration.microsecondsPerMinute / _micros : null;
}

class ReadingAnalysis {
  final wordSpeed = ReadingSpeed();
  final pageSpeed = ReadingSpeed();
  final days = <DateTime, ReadingTotals>{};
  final books = <String, ReadingTotals>{};
  late final rankedBooks = (books.entries.toList()
    ..sort((a, b) {
      final order = b.value.micros.compareTo(a.value.micros);
      return order != 0 ? order : a.key.compareTo(b.key);
    }));
  Iterable<MapEntry<String, ReadingTotals>> get topBooks => rankedBooks.take(5);
  final hours = List.filled(24, 0);
  int pageMicros = 0;
  List<int> get slots => [
    for (var hour = 0; hour < 24; hour += 6)
      (hours.getRange(hour, hour + 6).reduce((a, b) => a + b) / Duration.microsecondsPerSecond).round(),
  ];
  final total = ReadingTotals();
  int longestStreak = 0;

  ReadingAnalysis(Iterable<ReadingInterval> records, DateTime? start, DateTime end) {
    for (final record in records) {
      if (record.dailyDurationMicros case final duration?) {
        if ((start == null || !record.start.isBefore(start)) && record.start.isBefore(end)) {
          final day = DateTime(record.start.year, record.start.month, record.start.day);
          if (record.countsPages) pageMicros += duration;
          for (final totals in [
            days.putIfAbsent(day, ReadingTotals.new),
            books.putIfAbsent(record.bookId, ReadingTotals.new),
            total,
          ]) {
            totals.micros += duration;
            if (record.countsPages) {
              totals.pages += record.count;
            } else {
              totals.words += record.count;
            }
          }
        }
        continue;
      }
      var cursor = start != null && record.start.isBefore(start) ? start : record.start;
      final until = record.end.isAfter(end) ? end : record.end;
      if (!cursor.isBefore(until)) continue;
      (record.countsPages ? pageSpeed : wordSpeed).add(record, cursor, until);
      // 用会话两端的累计估算值相减，避免跨日分段取整后多算或少算。
      final duration = record.end.difference(record.start).inMicroseconds;
      int countAt(DateTime time) => (record.count * (time.difference(record.start).inMicroseconds / duration)).round();
      final book = books.putIfAbsent(record.bookId, ReadingTotals.new);
      if (record.countsPages) pageMicros += until.difference(cursor).inMicroseconds;
      // 按本地整点拆分，夏令时回拨时也累计重复的小时。
      while (cursor.isBefore(until)) {
        final day = DateTime(cursor.year, cursor.month, cursor.day);
        final boundary = cursor.add(
          Duration(
            hours: 1,
            minutes: -cursor.minute,
            seconds: -cursor.second,
            milliseconds: -cursor.millisecond,
            microseconds: -cursor.microsecond,
          ),
        );
        final stop = until.isBefore(boundary) ? until : boundary;
        final micros = stop.difference(cursor).inMicroseconds;
        final count = countAt(stop) - countAt(cursor);
        hours[cursor.hour] += micros;
        cursor = stop;
        final daily = days.putIfAbsent(day, ReadingTotals.new);
        for (final totals in [daily, book, total]) {
          totals.micros += micros;
          if (record.countsPages) {
            totals.pages += count;
          } else {
            totals.words += count;
          }
        }
      }
    }
    DateTime? next;
    var streak = 0;
    for (final day in days.keys.toList()..sort()) {
      streak = day == next ? streak + 1 : 1;
      if (streak > longestStreak) longestStreak = streak;
      next = DateTime(day.year, day.month, day.day + 1);
    }
  }
}

String readingDuration(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = seconds ~/ 60 % 60;
  if (seconds < 60) return '$seconds秒';
  return [if (hours > 0) '$hours小时', if (minutes > 0) '$minutes分钟'].join();
}
