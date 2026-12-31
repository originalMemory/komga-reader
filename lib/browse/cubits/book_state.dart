part of 'book_cubit.dart';

class BookState extends Equatable {
  @override
  List<Object?> get props => [];
}

class BookLoaded extends BookState {
  final BookPageVO vo;
  final ReadRecord? readRecord;
  final EpubManifest? manifest;
  final Book? nextBook;
  final Book? previousBook;
  /// 当前用于切换相邻图书的阅读列表名称。
  final String? readListContextName;

  BookLoaded({
    required this.vo,
    this.readRecord,
    this.manifest,
    this.nextBook,
    this.previousBook,
    this.readListContextName,
  });

  @override
  List<Object?> get props => [vo, readRecord, manifest, nextBook, previousBook, readListContextName];
}

class BookNeedUpdateId extends BookState {
  final String oldBookId;
  final String newBookId;

  BookNeedUpdateId({
    required this.oldBookId,
    required this.newBookId,
  });

  @override
  List<Object?> get props => [oldBookId, newBookId];
}
