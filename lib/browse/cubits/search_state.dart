part of 'search_cubit.dart';

enum SearchStatus { idle, waiting, loading, failed }

class SearchLoaded extends Equatable {
  final List<CommonCardVo> searchVos;
  final String keyword;
  final SearchStatus status;
  final bool searchSeries;
  final bool searchBooks;

  const SearchLoaded({
    required this.searchVos,
    this.keyword = '',
    this.status = SearchStatus.idle,
    this.searchSeries = true,
    this.searchBooks = true,
  });

  SearchLoaded copyWith({
    List<CommonCardVo>? searchVos,
    String? keyword,
    SearchStatus? status,
    bool? searchSeries,
    bool? searchBooks,
  }) {
    return SearchLoaded(
      searchVos: searchVos ?? this.searchVos,
      keyword: keyword ?? this.keyword,
      status: status ?? this.status,
      searchSeries: searchSeries ?? this.searchSeries,
      searchBooks: searchBooks ?? this.searchBooks,
    );
  }

  @override
  List<Object?> get props => [searchVos, keyword, searchSeries, searchBooks, status];
}
