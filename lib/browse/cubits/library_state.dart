part of 'library_cubit.dart';

/// @author wuhb
/// @createdOn 2025/11/27
/// 分页数据
class PaginationData extends Equatable {
  final List<CommonCardVo> cards;
  final List<BookGroup> groups;
  final int currentPage;
  final int totalPages;
  final int totalElements;

  const PaginationData({
    this.cards = const [],
    this.groups = const [],
    required this.currentPage,
    required this.totalPages,
    required this.totalElements,
  });

  PaginationData append(PaginationData next) => PaginationData(
    cards: [...cards, ...next.cards],
    groups: [...groups, ...next.groups],
    currentPage: next.currentPage,
    totalPages: next.totalPages,
    totalElements: next.totalElements,
  );

  @override
  List<Object?> get props => [cards, groups, currentPage, totalPages, totalElements];
}

/// @author wuhb
/// @createdOn 2025/11/27
/// 库子视图数据
class LibrarySubVo extends Equatable {
  final PaginationData paginationData;
  final FilterVo filterVo;

  const LibrarySubVo({
    this.paginationData = const PaginationData(currentPage: 0, totalPages: 0, totalElements: 0),
    required this.filterVo,
  });

  LibrarySubVo copyWith({PaginationData? paginationData, FilterVo? filterVo}) {
    return LibrarySubVo(
      paginationData: paginationData ?? this.paginationData,
      filterVo: filterVo ?? this.filterVo,
    );
  }

  @override
  List<Object?> get props => [paginationData, filterVo];
}

/// @author wuhb
/// @createdOn 2025/11/27
class LibraryLoaded extends BaseState with Loaded {
  final List<RecommendItemVo> recommendItemVos;
  final String libraryId;

  final bool loading;
  final bool failed;

  LibraryLoaded({required this.libraryId, this.recommendItemVos = const [], this.loading = false, this.failed = false});

  @override
  List<Object?> get props => [recommendItemVos, libraryId, loading, failed];
}
