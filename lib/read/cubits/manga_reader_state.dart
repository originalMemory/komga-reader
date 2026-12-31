part of 'manga_reader_cubit.dart';

enum MangaDirection { auto, leftToRight, rightToLeft, continuous }

// 保持原页序。相邻两页共用同一个左闭右开区间，单页模式不需要计算配对。
class MangaPairs {
  final MangaPages pages;
  final bool coverAlone;
  final int? split;

  MangaPairs(this.pages, {this.coverAlone = false, this.split});

  late final ranges = _build();

  List<({int start, int end})> _build() {
    bool standalone(int index) => (index == 0 && coverAlone) || index == split || pages.isDoublePage(index);

    final result = <({int start, int end})>[];
    while (result.length < pages.length) {
      final start = result.length;
      final pair = start + 1 < pages.length && !standalone(start) && !standalone(start + 1);
      final range = (start: start, end: start + (pair ? 2 : 1));
      result.add(range);
      if (pair) result.add(range);
    }
    return result;
  }
}

class MangaReaderLoaded extends Equatable {
  final MangaPairs pairs;
  final int page;
  final List<ReadBookmark> bookmarks;
  final PageMode pageMode;
  final int stripWidth;
  final FlipAnimType flipType;
  final bool fixedNightMode;
  final bool trimMargins;
  final MangaDirection direction;
  final MangaDirection seriesDirection;

  const MangaReaderLoaded({
    required this.pairs,
    required this.page,
    required this.pageMode,
    required this.stripWidth,
    required this.flipType,
    required this.fixedNightMode,
    required this.trimMargins,
    this.direction = MangaDirection.auto,
    required this.seriesDirection,
    this.bookmarks = const [],
  });

  MangaPages get pages => pairs.pages;
  MangaDirection get effectiveDirection => direction == MangaDirection.auto ? seriesDirection : direction;
  bool get rtl => effectiveDirection == MangaDirection.rightToLeft;
  bool get continuous => effectiveDirection == MangaDirection.continuous;
  static double stripWidthFor(int width, double available) => width == 0 ? available : min(available, width.toDouble());

  ({int start, int end}) rangeAt(int index) =>
      continuous || pageMode == PageMode.single ? (start: index, end: index + 1) : pairs.ranges[index];

  int get spreadStart => rangeAt(page).start;
  int get spreadEnd => rangeAt(page).end;
  int get visiblePages => spreadEnd - spreadStart;
  int get previous => spreadStart == 0 ? -1 : rangeAt(spreadStart - 1).start;
  bool showsPage(int index) => index >= spreadStart && index < spreadEnd;

  @override
  List<Object?> get props => [
    pairs,
    page,
    bookmarks,
    pageMode,
    stripWidth,
    flipType,
    fixedNightMode,
    trimMargins,
    direction,
    seriesDirection,
  ];

  MangaReaderLoaded copyWith({
    int? page,
    List<ReadBookmark>? bookmarks,
    PageMode? pageMode,
    int? stripWidth,
    FlipAnimType? flipType,
    bool? fixedNightMode,
    bool? trimMargins,
    MangaDirection? direction,
    MangaPairs? pairs,
  }) => MangaReaderLoaded(
    pairs: pairs ?? this.pairs,
    page: page ?? this.page,
    bookmarks: bookmarks ?? this.bookmarks,
    pageMode: pageMode ?? this.pageMode,
    stripWidth: stripWidth ?? this.stripWidth,
    flipType: flipType ?? this.flipType,
    fixedNightMode: fixedNightMode ?? this.fixedNightMode,
    trimMargins: trimMargins ?? this.trimMargins,
    direction: direction ?? this.direction,
    seriesDirection: seriesDirection,
  );
}
