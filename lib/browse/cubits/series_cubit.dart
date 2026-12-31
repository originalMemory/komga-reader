import 'package:dio/dio.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/browse/views/common_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

part 'series_state.dart';

/// @author wuhb
/// @createdOn 2025/11/26
/// 系列 Cubit
class SeriesCubit extends Cubit<SeriesState> {
  Series get series => state.series;
  final KomgaRepo _repo = KomgaRepo();
  static const int pageSize = 100;
  final Map<int, List<CommonCardVo>> _pageCache = {};
  int? _totalPages;
  int _request = 0;

  SeriesCubit({required Series series}) : super(SeriesState(series: series)) {
    BookAgent.instance.cacheSeriesDirection(series);
  }

  void updateSeries(Series updated) {
    if (isClosed || series.id != updated.id) return;
    BookAgent.instance.cacheSeriesDirection(updated);
    emit(state.copyWith(series: updated, loadFailed: state.loadFailed));
  }

  Future<List<Book>> booksForDownload(CancelToken cancel) async {
    final books = <Book>[];
    // 分页缓存可能早于刚刚的已读操作，选书时按服务器当前卷序重新获取。
    for (var page = 0; ; page++) {
      final result = await _repo.getBooksBySeriesId(seriesId: series.id, page: page, size: pageSize, cancelToken: cancel);
      books.addAll(result.content);
      if (result.last || result.content.isEmpty) return books;
    }
  }

  Future<void> loadBooks({required int page, bool clearCache = false}) async {
    final request = ++_request;
    if (clearCache) {
      _pageCache.clear();
      _totalPages = null;
    }

    // 检查缓存
    if (_pageCache.containsKey(page)) {
      emit(state.copyWith(cards: _pageCache[page]!, currentPage: page, totalPages: _totalPages ?? state.totalPages));
      return;
    }

    try {
      final bookList = await _repo.getBooksBySeriesId(seriesId: series.id, page: page, size: pageSize);
      final cards = await CommonCardVo.fromBooks(bookList.content);
      if (isClosed || request != _request) return;
      _pageCache[page] = cards;
      _totalPages = bookList.totalPages;
      emit(state.copyWith(cards: cards, currentPage: page, totalPages: bookList.totalPages));
    } catch (_) {
      if (isClosed || request != _request) return;
      if (state.cards.isEmpty) {
        emit(state.copyWith(loadFailed: true));
      } else {
        SmartDialog.showNotify(msg: '加载图书列表失败', notifyType: NotifyType.error);
      }
    }
  }
}
