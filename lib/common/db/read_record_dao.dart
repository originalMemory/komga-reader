import 'dart:async';

import 'package:drift/drift.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/model/reading_days.dart';
import 'package:komga_reader/common/helper/device_descriptor.dart';

part 'read_record_dao.g.dart';

/// 阅读记录表 DAO
@DriftAccessor(tables: [ReadRecords])
class ReadRecordDao extends DatabaseAccessor<DriftDB> with _$ReadRecordDaoMixin {
  ReadRecordDao(super.attachedDatabase);

  final _months = <DateTime, Stream<ReadingDays>>{};

  Stream<ReadingDays> watchMonth(DateTime date) {
    final start = DateTime(date.year, date.month);
    return _months.putIfAbsent(start, () {
      final end = DateTime(start.year, start.month + 1);
      final query = customSelect(
        'SELECT owner, summary FROM reading_months WHERE month_start = ? AND month_end = ?',
        variables: [Variable.withInt(start.microsecondsSinceEpoch), Variable.withInt(end.microsecondsSinceEpoch)],
        readsFrom: {readRecords},
      );
      final stream = query
          .watchSingleOrNull()
          .asyncMap<String>((row) {
            final owner = attachedDatabase.owner;
            return row != null && row.read<String>('owner') == owner
                ? row.read<String>('summary')
                : _buildMonth(start, end, owner);
          })
          .distinct()
          .map((summary) => decodeReadingMonth(start, summary));
      // 日期格和近七天共用一个订阅，后加入的组件立即取得当前值。
      ReadingDays? current;
      late StreamSubscription<ReadingDays> subscription;
      final events = StreamController<ReadingDays>.broadcast();
      events.onListen = () {
        subscription = stream.listen(
          (days) {
            current = days;
            events.add(days);
          },
          onError: events.addError,
          onDone: events.close,
        );
      };
      events.onCancel = () {
        subscription.cancel();
        current = null;
        _months.remove(start);
      };
      return Stream<ReadingDays>.multi((listener) {
        if (current != null) listener.add(current!);
        listener.onCancel = events.stream.listen(listener.add, onError: listener.addError, onDone: listener.close).cancel;
      });
    });
  }

  Selectable<ReadingInterval> intervals(DateTime? start, DateTime? end, String owner, {ReadCountType? type, String? bookId}) {
    // 时刻按微秒和半开区间比较；日汇总按原统计日比较，切换时区也不跨日。
    final day = readRecords.statisticDate;
    final from = readRecords.startAtMicros;
    final to = readRecords.endAtMicros;
    final query = selectOnly(readRecords)
      ..addColumns([
        readRecords.bookId,
        day,
        readRecords.dailyDurationMicros,
        from,
        to,
        readRecords.countType,
        readRecords.readCount,
      ])
      ..where(readRecords.owner.equals(owner));
    if (end != null) {
      query.where(
        from.isSmallerThanValue(end.microsecondsSinceEpoch) | day.isSmallerThanValue(end.toIso8601String().split('T').first),
      );
    }
    if (start != null) {
      query.where(
        to.isBiggerThanValue(start.microsecondsSinceEpoch) | day.isBiggerOrEqualValue(start.toIso8601String().split('T').first),
      );
    }
    if (bookId != null) query.where(readRecords.bookId.equals(bookId));
    if (type != null) query.where(readRecords.countType.equals(type.name));
    return query.map((r) {
      final date = r.read(day);
      final begin = date == null ? DateTime.fromMicrosecondsSinceEpoch(r.read(from)!) : DateTime.parse(date);
      return (
        bookId: r.read(readRecords.bookId)!,
        dailyDurationMicros: r.read(readRecords.dailyDurationMicros),
        start: begin,
        end: date == null ? DateTime.fromMicrosecondsSinceEpoch(r.read(to)!) : begin,
        countsPages: r.read(readRecords.countType) == ReadCountType.page.name,
        count: r.read(readRecords.readCount)!,
      );
    });
  }

  Future<double?> recentSpeed(ReadCountType type) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - 29);
    final end = DateTime(now.year, now.month, now.day + 1);
    final records = await intervals(start, end, attachedDatabase.owner, type: type).get();
    final speed = ReadingSpeed();
    for (final record in records) {
      speed.add(record, start, end);
    }
    return speed.perMinute;
  }

  Future<String> _buildMonth(DateTime start, DateTime end, String owner) {
    return transaction(() async {
      final records = await intervals(start, end, owner).get();
      final summary = encodeReadingMonth(records, start, end);
      await customInsert(
        'INSERT OR REPLACE INTO reading_months (month_start, month_end, owner, summary) VALUES (?, ?, ?, ?)',
        variables: [
          Variable.withInt(start.microsecondsSinceEpoch),
          Variable.withInt(end.microsecondsSinceEpoch),
          Variable.withString(owner),
          Variable.withString(summary),
        ],
      );
      return summary;
    });
  }

  Future<void> insert({
    required String bookId,
    required ReadCountType countType,
    required int readCount,
    required DateTime startAt,
    required ReadingStartReason startReason,
    required String startPosition,
    String? startPositionName,
    required DateTime endAt,
    required ReadingEndReason endReason,
    required String endPosition,
    String? endPositionName,
  }) async {
    final account = attachedDatabase.owner;
    final device = await readingDeviceDescriptor;
    await into(readRecords).insert(
      ReadRecordsCompanion.insert(
        owner: Value(account),
        device: Value(device),
        bookId: bookId,
        countType: Value(countType),
        readCount: Value(readCount),
        startAtMicros: Value(startAt.microsecondsSinceEpoch),
        endAtMicros: Value(endAt.microsecondsSinceEpoch),
        startReason: startReason.name,
        startPosition: startPosition,
        startPositionName: Value(startPositionName),
        endReason: endReason.name,
        endPosition: endPosition,
        endPositionName: Value(endPositionName),
      ),
    );
  }

  static const _time = "coalesce(start_at_micros, cast(strftime('%s', statistic_date, 'utc') as integer) * 1000000)";

  // 先按全局顺序标出相邻书目，再筛选本书，避免跨过其他书合并。
  Stream<List<({ReadRecord record, bool adjacent})>> watchBookHistory(String bookId) => customSelect(
    '''
    WITH ordered AS (
      SELECT id, book_id, lag(book_id) OVER (ORDER BY $_time DESC, id DESC) AS newer
      FROM read_records WHERE owner = ?
    )
    SELECT r.*, ordered.newer FROM ordered JOIN read_records r ON r.id = ordered.id
    WHERE ordered.book_id = ? ORDER BY $_time DESC, r.id DESC
    ''',
    variables: [Variable(attachedDatabase.owner), Variable(bookId)],
    readsFrom: {readRecords},
  ).map((row) => (record: readRecords.map(row.data), adjacent: row.readNullable<String>('newer') == bookId)).watch();

  Stream<List<int>> watchYears() =>
      customSelect(
        '''
    SELECT DISTINCT
      coalesce(substr(statistic_date, 1, 4), strftime('%Y', start_at_micros / 1000000, 'unixepoch', 'localtime')) AS first_year,
      coalesce(substr(statistic_date, 1, 4), strftime('%Y', (end_at_micros - 1) / 1000000, 'unixepoch', 'localtime')) AS last_year
    FROM read_records WHERE owner = ?
    ''',
        variables: [Variable(attachedDatabase.owner)],
        readsFrom: {readRecords, attachedDatabase.readBookmarks},
      ).watch().map((rows) {
        final years = <int>{};
        for (final row in rows) {
          final last = int.parse(row.read<String>('last_year'));
          for (var year = int.parse(row.read<String>('first_year')); year <= last; year++) {
            years.add(year);
          }
        }
        return years.toList()..sort((a, b) => b.compareTo(a));
      });

  /// 分页查询阅读记录（按开始时间倒序）
  Future<List<ReadRecord>> getPage({required int offset, required int limit}) async {
    final query = select(readRecords)
      ..where((t) => t.owner.equals(attachedDatabase.owner))
      ..orderBy([(tbl) => OrderingTerm.desc(const CustomExpression<int>(_time)), (tbl) => OrderingTerm.desc(tbl.id)])
      ..limit(limit, offset: offset);
    return query.get();
  }

  Future<ReadRecord?> getLastRecord({String? bookId}) {
    final query = select(readRecords)..where((t) => t.owner.equals(attachedDatabase.owner) & t.endAtMicros.isNotNull());
    if (bookId != null) query.where((t) => t.bookId.equals(bookId));
    return (query
          ..orderBy([(t) => OrderingTerm.desc(t.endAtMicros), (t) => OrderingTerm.desc(t.id)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<Map<String, ReadRecord>> latestByBook({List<String>? bookIds}) async {
    if (bookIds != null && bookIds.isEmpty) return {};
    final filter = bookIds == null ? '' : 'AND book_id IN (${List.filled(bookIds.length, '?').join(',')})';
    final rows = await customSelect(
      '''
      SELECT * FROM read_records WHERE id IN (
        SELECT id FROM (
          SELECT id, ROW_NUMBER() OVER (PARTITION BY book_id ORDER BY end_at_micros DESC, id DESC) AS rn
          FROM read_records WHERE owner = ? AND end_at_micros IS NOT NULL $filter
        ) WHERE rn = 1
      )
      ''',
      variables: [Variable.withString(attachedDatabase.owner), if (bookIds != null) ...bookIds.map(Variable.withString)],
    ).map((row) => readRecords.map(row.data)).get();
    return {for (final row in rows) row.bookId: row};
  }
}
