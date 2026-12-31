import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:uuid/uuid.dart';
import 'package:komga_reader/common/db/read_bookmark_dao.dart';
import 'package:komga_reader/common/db/read_record_dao.dart';
import 'package:komga_reader/common/db/book_info_dao.dart';
import 'package:path/path.dart' as p;
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/platform_value.dart';

part 'drift_db.g.dart';

@DriftDatabase(tables: [ReadRecords, ReadBookmarks, BookInfos], daos: [ReadRecordDao, ReadBookmarkDao, BookInfoDao])
class DriftDB extends _$DriftDB {
  DriftDB._()
    : super(NativeDatabase(File(p.join(appDataDirectory.path, 'komga_${GlobalConstant.instance.accountKey}.db'))));

  static DriftDB? _instance;
  static DriftDB get instance => _instance ??= DriftDB._();

  static Future<void> reset() async {
    final db = _instance;
    _instance = null;
    await db?.close();
  }

  Future<void> clearAll() => batch((batch) {
    batch.deleteAll(readRecords);
    batch.deleteAll(readBookmarks);
    batch.deleteAll(bookInfos);
    batch.customStatement('DELETE FROM reading_months');
  });

  static const deleteUnsharedBook = '''
    DELETE FROM book_infos WHERE book_id = ?1
    AND NOT EXISTS (SELECT 1 FROM read_records WHERE book_id = ?1 AND owner != ?2)
    AND NOT EXISTS (SELECT 1 FROM read_bookmarks WHERE book_id = ?1 AND owner != ?2)
  ''';

  Future<void> updateBookId(String oldId, String newId) => batch((batch) {
    final bookId = Value(newId);
    final updatedAt = Value(DateTime.now());
    // 只迁移当前账号的关联，其他账号仍可能使用原书号。
    batch.customStatement('''
      INSERT OR IGNORE INTO book_infos (book_id, name, author, media_type, created_at, updated_at)
      SELECT ?, name, author, media_type, created_at, unixepoch() FROM book_infos WHERE book_id = ?
    ''', [newId, oldId]);
    batch.customStatement(deleteUnsharedBook, [oldId, owner]);
    batch.update(
      readRecords,
      ReadRecordsCompanion(bookId: bookId, updatedAt: updatedAt),
      where: (t) => t.owner.equals(owner) & t.bookId.equals(oldId),
    );
    batch.update(
      readBookmarks,
      ReadBookmarksCompanion(bookId: bookId, updatedAt: updatedAt),
      where: (t) => t.owner.equals(owner) & t.bookId.equals(oldId),
    );
  });

  @override
  int get schemaVersion => 1;

  String get owner => '';

  Future<void> _createReadingMonths() async {
    await customStatement("""
      CREATE TABLE IF NOT EXISTS reading_months (
        month_start INTEGER PRIMARY KEY,
        month_end INTEGER NOT NULL,
        owner TEXT NOT NULL,
        summary TEXT NOT NULL
      )
    """);
    String overlaps(String row) =>
        """
      (month_start < $row.end_at_micros AND month_end > $row.start_at_micros)
      OR substr($row.statistic_date, 1, 7) = strftime('%Y-%m', month_start / 1000000, 'unixepoch', 'localtime')
    """;
    await customStatement("""
      CREATE TRIGGER reading_month_insert AFTER INSERT ON read_records
      BEGIN
        DELETE FROM reading_months WHERE ${overlaps('NEW')};
      END
    """);
    await customStatement("""
      CREATE TRIGGER reading_month_delete AFTER DELETE ON read_records
      BEGIN
        DELETE FROM reading_months WHERE ${overlaps('OLD')};
      END
    """);
    await customStatement("""
      CREATE TRIGGER reading_month_update AFTER UPDATE OF
        book_id, owner, start_at_micros, end_at_micros, statistic_date, daily_duration_micros ON read_records
      BEGIN
        DELETE FROM reading_months WHERE ${overlaps('OLD')} OR ${overlaps('NEW')};
      END
    """);
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createReadingMonths();
    },
  );
}

class ReadBookmarks extends Table {
  TextColumn get owner => text().withDefault(const Constant(''))();
  TextColumn get uuid => text().clientDefault(const Uuid().v4)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {owner, uuid},
  ];

  TextColumn get kind => text().withDefault(const Constant('highlight'))();

  /// 主键，自增
  IntColumn get id => integer().autoIncrement()();

  /// 图书 ID
  TextColumn get bookId => text()();

  /// 书签文本
  TextColumn get content => text()();

  /// 位置（章节索引）
  IntColumn get position => integer()();

  /// 位置名称
  TextColumn get positionName => text().nullable()();

  /// 定位信息（Locator JSON，用于精确定位文本位置）
  TextColumn get locator => text().nullable()();

  /// 兼容已有数据库和备份格式。
  IntColumn get syncState => integer().withDefault(const Constant(0))();

  /// 创建时间
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// 修改时间
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 阅读记录表
class ReadRecords extends Table {
  TextColumn get owner => text().withDefault(const Constant(''))();
  TextColumn get uuid => text().clientDefault(const Uuid().v4)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {owner, uuid},
  ];

  IntColumn get id => integer().autoIncrement()();
  TextColumn get bookId => text()();

  // 真实会话保存起止时刻。历史日汇总只有本地日历日期和时长，不参与续读。
  IntColumn get startAtMicros => integer().nullable()();
  IntColumn get endAtMicros => integer().nullable()();
  TextColumn get statisticDate => text().nullable()();
  IntColumn get dailyDurationMicros => integer().nullable()();

  TextColumn get startReason => text()();

  /// 逻辑位置 x 与可选分页后缀，见 [EpubReaderIndex.encodeStored]
  TextColumn get startPosition => text()();

  /// 开始位置名称
  TextColumn get startPositionName => text().nullable()();

  /// 结束原因
  TextColumn get endReason => text()();

  TextColumn get endPosition => text()();

  /// 结束位置名称
  TextColumn get endPositionName => text().nullable()();

  /// 上报用：平台 + 设备信息
  TextColumn get device => text().nullable()();

  TextColumn get countType => textEnum<ReadCountType>().withDefault(const Constant('word'))();
  IntColumn get readCount => integer().withDefault(const Constant(0))();

  /// 兼容已有数据库和备份格式。
  IntColumn get syncState => integer().withDefault(const Constant(0))();

  /// 创建时间
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// 修改时间
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

extension ReadingTime on ReadRecord {
  bool get isDaily => statisticDate != null;
  DateTime get startAt =>
      isDaily ? DateTime.parse(statisticDate!) : DateTime.fromMicrosecondsSinceEpoch(startAtMicros!);
  DateTime get endAt => isDaily ? startAt : DateTime.fromMicrosecondsSinceEpoch(endAtMicros!);
  int get durationMicros => dailyDurationMicros ?? (endAtMicros! - startAtMicros!);
}

/// 图书信息表
class BookInfos extends Table {
  /// 主键，自增
  IntColumn get id => integer().autoIncrement()();

  /// 图书 ID
  TextColumn get bookId => text().unique()();

  /// 书名
  TextColumn get name => text()();

  /// 作者
  TextColumn get author => text().nullable()();

  /// 媒体类型
  TextColumn get mediaType => text()();

  /// 创建时间
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// 修改时间
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

enum ReadingStartReason { manualEnter, backForeground }

enum ReadingEndReason { manualReturn, enterBackground }

enum ReadCountType {
  word('字'),
  page('页');

  final String unit;
  const ReadCountType(this.unit);
}
