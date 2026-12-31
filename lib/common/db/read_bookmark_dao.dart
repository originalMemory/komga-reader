import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:komga_reader/common/db/drift_db.dart';

part 'read_bookmark_dao.g.dart';

@DriftAccessor(tables: [ReadBookmarks])
class ReadBookmarkDao extends DatabaseAccessor<DriftDB> with _$ReadBookmarkDaoMixin {
  ReadBookmarkDao(super.attachedDatabase);

  Future<List<ReadBookmark>> inYear(DateTime start, DateTime end, String owner) =>
      (select(readBookmarks)
        ..where((m) => m.owner.equals(owner) & m.createdAt.isBiggerOrEqualValue(start) & m.createdAt.isSmallerThanValue(end))
        ..orderBy([(m) => OrderingTerm.desc(m.createdAt)])).get();

  Stream<List<ReadBookmark>> watchBook(String bookId) {
    return (select(readBookmarks)
          ..where((t) => t.bookId.equals(bookId))
          ..orderBy([(t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.asc(t.createdAt)]))
        .watch()
        .map((rows) {
          final owner = attachedDatabase.owner;
          return rows.where((row) => row.owner == owner).toList();
        });
  }

  Stream<List<({ReadBookmark mark, String title, String? mediaType})>> watchAll() {
    final books = attachedDatabase.bookInfos;
    final query = select(readBookmarks).join([leftOuterJoin(books, books.bookId.equalsExp(readBookmarks.bookId))])
      ..where(readBookmarks.owner.equals(attachedDatabase.owner))
      ..orderBy([OrderingTerm.desc(readBookmarks.createdAt), OrderingTerm.desc(readBookmarks.id)]);
    return query.watch().map(
      (rows) => rows.map((row) {
        final mark = row.readTable(readBookmarks);
        final book = row.readTableOrNull(books);
        return (mark: mark, title: book?.name ?? '未知图书（${mark.bookId}）', mediaType: book?.mediaType);
      }).toList(),
    );
  }

  Future<void> insert({
    required String bookId,
    required String kind,
    required String content,
    required int position,
    required String positionName,
    String? locator,
  }) async {
    await into(readBookmarks).insert(
      ReadBookmarksCompanion.insert(
        owner: Value(attachedDatabase.owner),
        bookId: bookId,
        kind: Value(kind),
        position: position,
        content: content,
        positionName: Value(positionName),
        locator: Value(locator),
      ),
    );
  }

  Future<void> del(ReadBookmark mark) => delete(readBookmarks).delete(mark);
}

extension BookmarkLocation on ReadBookmark {
  Map<String, dynamic>? get location {
    if (locator == null) return null;
    try {
      final data = jsonDecode(locator!);
      if (data is Map<String, dynamic> &&
          data['href'] is String &&
          data['start'] is int &&
          data['prefix'] is String &&
          data['suffix'] is String) {
        return data;
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
