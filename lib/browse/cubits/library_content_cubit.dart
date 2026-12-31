import 'package:komga_reader/browse/views/book_group.dart';
import 'dart:async';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/foundation.dart';
import 'package:komga_reader/browse/cubits/library_cubit.dart';
import 'package:komga_reader/browse/models/common_list.dart';
import 'package:komga_reader/browse/models/filter_vo.dart';
import 'package:komga_reader/browse/models/komga_collection.dart';
import 'package:komga_reader/browse/models/read_list.dart';
import 'package:komga_reader/browse/models/sort_field.dart';
import 'package:komga_reader/browse/views/common_card.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/extension/extension.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/browse/helper/filter_storage.dart';

part 'library_content_state.dart';

abstract class LibraryContentCubit extends CommonCubit {
  final KomgaRepo _repo = KomgaRepo();
  StreamSubscription? _bookPageDisposedSub;
  int pageSize = isDesktop ? 20 : 21;
  int _request = 0;
  List<Map<String, dynamic>>? _conditions;
  final Map<int, PaginationData> _pageCache = {};

  List<Author>? _authors;
  Future<List<Author>> loadAuthors() async => _authors ??= await _repo.getAuthors(libraryId);

  final String libraryId;
  final List<StatusFilterType>? statusTypes;

  late LibrarySubVo _vo;

  LibraryContentCubit({required this.libraryId, this.statusTypes}) {
    _vo = LibrarySubVo(filterVo: FilterStorage.restore(libraryId, _filterContentType, getSortFields()));
    _bookPageDisposedSub = EventUtil.listen<BookPageDisposedEvent>(onData: _checkBookPageDisposed);
  }

  String get _filterContentType {
    if (this is SeriesLibraryContentCubit) return 'series';
    if (this is BookLibraryContentCubit) return 'books';
    return runtimeType.toString();
  }

  bool get usesGenres => FilterStorage.usesGenres(libraryId);

  Future<void> _saveFilter(FilterVo filterVo) async {
    try {
      final key = FilterStorage.key(libraryId: libraryId, contentType: _filterContentType);
      await GlobalConstant.instance.commonBox.put(key, {
        'sortInfo': {
          'field': filterVo.sortInfo.fields.safeValue(filterVo.sortInfo.curFieldIndex)?.value,
          'direction': filterVo.sortInfo.direction.value,
        },
        (usesGenres ? 'genreStates' : 'tagStates'): {
          for (final entry in filterVo.tagStates.entries)
            if (entry.value != TagSelectionState.unselected) entry.key: entry.value.name,
        },
        'selectedAuthors': filterVo.selectedAuthors.map((author) => author.toJson()).toList(),
        'tagCombineType': filterVo.tagCombineType.name,
        'authorCombineType': filterVo.authorCombineType.name,
        'statusFilters': {for (final entry in filterVo.statusFilters.entries) entry.key.name: entry.value.name},
      });
    } catch (e, stackTrace) {
      if (kDebugMode) debugPrint('保存筛选条件失败: $e\n$stackTrace');
    }
  }

  /// 从API加载数据
  Future<PaginationData> loadDataFromApi({
    required List<Map<String, dynamic>> filterCondition,
    required String sort,
    required int page,
    required int size,
  });

  /// 获取排序字段列表
  List<SortField> getSortFields();

  /// 是否需要在图书页面关闭时更新（系列不需要，图书需要）
  bool shouldUpdateOnBookPageDisposed();

  @override
  Future<void> close() async {
    _bookPageDisposedSub?.cancel();
    await super.close();
  }

  @override
  Future load() async {
    if (!GlobalConstant.instance.isLogin) {
      emit(CommonEmpty(hintText: '未登录没有数据'));
      return;
    }
    if (libraryId.isEmpty) {
      emit(CommonLoadError.any(Exception('库ID为空')));
      return;
    }

    emit(CommonLoading());
    if (statusTypes != null) await _loadTags();
    if (!isClosed) await loadData(page: 0, clearCache: true);
  }

  Future _loadTags() async {
    try {
      final tags = await switch (this) {
        _ when usesGenres => _repo.getGenres(libraryId),
        BookLibraryContentCubit() => _repo.getBookTags(libraryId),
        _ => _repo.getSeriesTags(libraryId),
      };
      // 初始化标签状态，默认为未选中
      _vo = _vo.copyWith(
        filterVo: _vo.filterVo.copyWith(
          tagStates: {for (var tag in tags) tag: _vo.filterVo.tagStates[tag] ?? TagSelectionState.unselected},
        ),
      );
    } catch (_) {
      // 标签不可用时仍加载图书列表。
    }
  }

  void _emitLoaded() {
    emit(LibraryContentLoaded(vo: _vo));
  }

  bool _loading = false;

  Future<IndicatorResult> loadMore() async {
    if (isDesktop || _loading) return IndicatorResult.none;
    final page = _vo.paginationData;
    if (page.currentPage + 1 >= page.totalPages) return IndicatorResult.noMore;
    return loadData(page: page.currentPage + 1, append: true);
  }

  Future<IndicatorResult> loadData({required int page, bool clearCache = false, int? size, bool append = false}) async {
    if (libraryId.isEmpty) return IndicatorResult.none;
    final request = ++_request;

    if (clearCache) {
      _pageCache.clear();
      _conditions = null;
    }
    if (isDesktop) {
      final cached = size == null ? _pageCache[page] : null;
      if (cached != null) {
        _loading = false;
        _vo = _vo.copyWith(paginationData: cached);
        _emitLoaded();
        return IndicatorResult.success;
      }
      if (state is LibraryContentLoaded) emit(LibraryContentLoaded(vo: _vo, loading: true));
    }

    _loading = true;
    try {
      final filterCondition = _conditions ??
          await _repo.resolveFilter(_vo.filterVo, libraryId, genres: usesGenres, books: this is BookLibraryContentCubit);
      if (isClosed || request != _request) return IndicatorResult.none;
      _conditions = filterCondition;
      final result = filterCondition == null
          ? const PaginationData(currentPage: 0, totalPages: 0, totalElements: 0)
          : await loadDataFromApi(
              filterCondition: filterCondition,
              sort: _vo.filterVo.sortInfo.toSortString(),
              page: page,
              size: size ?? pageSize,
            );
      if (isClosed || request != _request) return IndicatorResult.none;
      if (isDesktop) {
        if (page > 0 && page >= result.totalPages) {
          return await loadData(page: result.totalPages > 0 ? result.totalPages - 1 : 0, size: size, clearCache: true);
        }
        if (size != null) {
          pageSize = size;
          _pageCache.clear();
        }
        _pageCache[page] = result;
      }
      _vo = _vo.copyWith(paginationData: append ? _vo.paginationData.append(result) : result);
      _emitLoaded();
      return append && page + 1 >= result.totalPages ? IndicatorResult.noMore : IndicatorResult.success;
    } catch (e) {
      if (isClosed || request != _request) return IndicatorResult.none;
      if (state is Loading) {
        emit(CommonLoadError.any(e));
      } else {
        emit(CommonNotify.error('加载列表失败'));
        _emitLoaded();
      }
      return IndicatorResult.fail;
    } finally {
      if (request == _request) _loading = false;
    }
  }

  /// 更新筛选
  /// [filterVo] 新的筛选数据
  void updateFilter(FilterVo filterVo) {
    _vo = LibrarySubVo(filterVo: filterVo);
    unawaited(_saveFilter(filterVo));
    _emitLoaded();
    loadData(page: 0, clearCache: true);
  }

  void _checkBookPageDisposed(BookPageDisposedEvent event) async {
    if (libraryId != event.book.libraryId) return;
    final filter = _vo.filterVo;
    if (filter.sortInfo.isReadingDateSort() ||
        filter.statusFilters.entries.any((e) => e.key.isReadStatusFilter() && e.value != TagSelectionState.unselected)) {
      loadData(page: 0, clearCache: true);
    } else if (shouldUpdateOnBookPageDisposed()) {
      final page = _vo.paginationData;
      _pageCache.removeWhere((_, cached) => cached.cards.any((card) => card.id == event.bookId));
      final index = page.cards.indexWhere((card) => card.id == event.bookId);
      if (index == -1) return;
      try {
        final book = await event.updatedBook;
        if (isClosed || !identical(page, _vo.paginationData)) return;
        final updated = PaginationData(
          cards: [...page.cards]..[index] = CommonCardVo.fromBook(book, progress: event.progress),
          currentPage: page.currentPage,
          totalPages: page.totalPages,
          totalElements: page.totalElements,
        );
        if (isDesktop) _pageCache[page.currentPage] = updated;
        _vo = _vo.copyWith(paginationData: updated);
        _emitLoaded();
      } catch (_) {
        // 刷新失败时保留现有书卡。
      }
    }
  }
}

/// 系列内容 Cubit
class SeriesLibraryContentCubit extends LibraryContentCubit {
  SeriesLibraryContentCubit({required super.libraryId})
      : super(statusTypes: StatusFilterType.seriesTypes());

  @override
  Future<PaginationData> loadDataFromApi({
    required List<Map<String, dynamic>> filterCondition,
    required String sort,
    required int page,
    required int size,
  }) async {
    final seriesList = await _repo.getSeriesList(
      libraryIds: [libraryId],
      additionalConditions: filterCondition,
      sort: sort,
      page: page,
      size: size,
    );
    final cards = seriesList.content.map((series) => CommonCardVo.fromSeries(series)).toList();
    return PaginationData(
      currentPage: page,
      cards: cards,
      totalPages: seriesList.totalPages,
      totalElements: seriesList.totalElements,
    );
  }

  @override
  List<SortField> getSortFields() => seriesSortFields;

  @override
  bool shouldUpdateOnBookPageDisposed() => false;
}

/// 图书内容 Cubit
class BookLibraryContentCubit extends LibraryContentCubit {
  BookLibraryContentCubit({required super.libraryId})
      : super(statusTypes: StatusFilterType.bookTypes());

  @override
  Future<PaginationData> loadDataFromApi({
    required List<Map<String, dynamic>> filterCondition,
    required String sort,
    required int page,
    required int size,
  }) async {
    final bookList = await _repo.getBooksList(
      libraryIds: [libraryId],
      additionalConditions: filterCondition,
      sort: sort,
      page: page,
      size: size,
    );
    final cards = await CommonCardVo.fromBooks(bookList.content);
    return PaginationData(
      currentPage: page,
      cards: cards,
      totalPages: bookList.totalPages,
      totalElements: bookList.totalElements,
    );
  }

  @override
  List<SortField> getSortFields() => bookSortFields;

  @override
  bool shouldUpdateOnBookPageDisposed() => true;
}

/// 阅读列表内容 Cubit
class ReadListLibraryContentCubit extends LibraryContentCubit {
  ReadListLibraryContentCubit({required super.libraryId}) : super(statusTypes: null);

  @override
  Future<PaginationData> loadDataFromApi({
    required List<Map<String, dynamic>> filterCondition,
    required String sort,
    required int page,
    required int size,
  }) async {
    final CommonList<ReadList> readListList = await _repo.getReadListsList(
      libraryIds: [libraryId],
      page: page,
      size: size,
    );
    return PaginationData(
      currentPage: page,
      groups: readListList.content.map(BookGroup.readList).toList(),
      totalPages: readListList.totalPages,
      totalElements: readListList.totalElements,
    );
  }

  @override
  List<SortField> getSortFields() => [];

  @override
  bool shouldUpdateOnBookPageDisposed() => false;
}

/// 收藏（Collections）内容 Cubit，与 [ReadListLibraryContentCubit] 对仗
class CollectionLibraryContentCubit extends LibraryContentCubit {
  CollectionLibraryContentCubit({required super.libraryId}) : super(statusTypes: null);

  @override
  Future<PaginationData> loadDataFromApi({
    required List<Map<String, dynamic>> filterCondition,
    required String sort,
    required int page,
    required int size,
  }) async {
    final CommonList<KomgaCollection> list = await _repo.getCollectionsList(
      libraryIds: [libraryId],
      page: page,
      size: size,
    );
    return PaginationData(
      currentPage: page,
      groups: list.content.map(BookGroup.collection).toList(),
      totalPages: list.totalPages,
      totalElements: list.totalElements,
    );
  }

  @override
  List<SortField> getSortFields() => [];

  @override
  bool shouldUpdateOnBookPageDisposed() => false;
}
