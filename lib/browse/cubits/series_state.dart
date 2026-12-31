part of 'series_cubit.dart';

class SeriesState extends Equatable {
  final Series series;
  final List<CommonCardVo> cards;
  final bool loadFailed;
  final int currentPage;
  final int totalPages;

  const SeriesState({
    required this.series,
    this.cards = const [],
    this.loadFailed = false,
    this.currentPage = 0,
    this.totalPages = 0,
  });

  SeriesState copyWith({
    Series? series,
    List<CommonCardVo>? cards,
    bool loadFailed = false,
    int? currentPage,
    int? totalPages,
  }) {
    return SeriesState(
      series: series ?? this.series,
      cards: cards ?? this.cards,
      loadFailed: loadFailed,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
    );
  }

  @override
  List<Object?> get props => [series, cards, currentPage, totalPages, loadFailed];
}
