part of 'local_book_cubit.dart';

enum LocalFormat { all, epub, manga }

enum LocalSort {
  title('书名'),
  size('文件大小'),
  recent('最近阅读'),
  downloaded('下载时间');

  final String label;
  const LocalSort(this.label);
}

typedef LocalBook = ({CommonCardVo card, int bytes, int lastRead, int downloadedAt});

class LocalBookLoaded {
  final List<LocalBook> books;
  final LocalFormat format;
  final LocalSort sort;

  LocalBookLoaded({this.books = const [], this.format = LocalFormat.all, this.sort = LocalSort.title});

  late final visible =
      books.where((item) {
        final manga = (item.card.data as Book).media.mediaType.isManga;
        return switch (format) {
          LocalFormat.all => true,
          LocalFormat.epub => !manga,
          LocalFormat.manga => manga,
        };
      }).toList()..sort((a, b) {
        final order = switch (sort) {
          LocalSort.title => 0,
          LocalSort.size => b.bytes.compareTo(a.bytes),
          LocalSort.recent => b.lastRead.compareTo(a.lastRead),
          LocalSort.downloaded => b.downloadedAt.compareTo(a.downloadedAt),
        };
        return order != 0 ? order : a.card.title.compareTo(b.card.title);
      });

  late final cards = [for (final item in visible) item.card];
  late final byId = {for (final item in books) item.card.id: item.card};
  late final totalBytes = visible.fold(0, (sum, item) => sum + item.bytes);
  late final reading = cards.where((card) => card.progress > 0 && card.progress < 1).length;

  LocalBookLoaded copyWith({List<LocalBook>? books, LocalFormat? format, LocalSort? sort}) =>
      LocalBookLoaded(books: books ?? this.books, format: format ?? this.format, sort: sort ?? this.sort);
}
