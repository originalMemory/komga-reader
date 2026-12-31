import 'package:drift/drift.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/model/book.dart';

part 'book_info_dao.g.dart';

/// 图书信息表 DAO
@DriftAccessor(tables: [BookInfos])
class BookInfoDao extends DatabaseAccessor<DriftDB> with _$BookInfoDaoMixin {
  BookInfoDao(super.attachedDatabase);

  String? _author(Book book) {
    final names = book.metadata.authors.map((a) => a.name).join(',');
    return names.isEmpty ? null : names;
  }

  Future<void> insertIfAbsent(Book book) async {
    await into(bookInfos).insert(
      BookInfosCompanion.insert(
        bookId: book.id,
        name: book.metadata.title.isEmpty ? book.name : book.metadata.title,
        author: Value(_author(book)),
        mediaType: book.media.mediaType.value,
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<Map<String, BookInfo>> getByBookIds(Iterable<String> ids) async {
    final rows = await (select(bookInfos)..where((book) => book.bookId.isIn(ids))).get();
    return {for (final book in rows) book.bookId: book};
  }

  // 共享书目只有被当前账号的记录或书签引用时才属于该账号。
  static const _ownedBooks = '''
    SELECT * FROM book_infos WHERE book_id IN (
      SELECT book_id FROM read_records WHERE owner = ?1
      UNION SELECT book_id FROM read_bookmarks WHERE owner = ?1
    )
  ''';

  Future<List<BookInfo>> forOwner(String owner) =>
      customSelect(_ownedBooks, variables: [Variable(owner)])
          .map((row) => bookInfos.map(row.data))
          .get();

  /// 同名同作者有多个候选时，无法确定旧 ID。
  Future<BookInfo?> findPrevious(Book book) async {
    final author = _author(book);
    final matches = await customSelect(
      '''
      $_ownedBooks
      AND book_id != ?2 AND media_type = ?3 AND name = ?4 AND coalesce(author, '') = ?5 LIMIT 2
      ''',
      variables: [
        Variable(attachedDatabase.owner),
        Variable(book.id),
        Variable(book.media.mediaType.value),
        Variable(book.metadata.title.isEmpty ? book.name : book.metadata.title),
        Variable(author ?? ''),
      ],
    ).map((row) => bookInfos.map(row.data)).get();
    return matches.singleOrNull;
  }
}
