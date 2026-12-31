import 'dart:async';
import 'package:komga_reader/common/global_constant.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/browse/views/common_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/common/api/komga_repo.dart';

part 'search_state.dart';

class SearchCubit extends Cubit<SearchLoaded> {
  final KomgaRepo _repo = KomgaRepo();
  Timer? _debounceTimer;

  final _box = GlobalConstant.instance.commonBox;
  final _historyKey = 'recentSearches:${GlobalConstant.instance.baseUrl}:${GlobalConstant.instance.komgaUser!.id}';

  SearchCubit() : super(const SearchLoaded(searchVos: []));

  List<String> get history => (_box.get(_historyKey, defaultValue: const <String>[]) as List).cast<String>();

  void removeHistory([String? keyword]) {
    if (keyword == null) {
      _box.delete(_historyKey);
    } else {
      _box.put(_historyKey, history.where((entry) => entry != keyword).toList());
    }
  }

  void updateKeyword(String keyword, {bool immediate = false}) {
    keyword = keyword.trim();
    _debounceTimer?.cancel();
    emit(
      state.copyWith(
        keyword: keyword,
        searchVos: keyword.isEmpty ? const [] : state.searchVos,
        status: keyword.isEmpty ? SearchStatus.idle : SearchStatus.waiting,
      ),
    );
    if (keyword.isEmpty) return;
    if (immediate) {
      search();
    } else {
      _debounceTimer = Timer(const Duration(milliseconds: 500), search);
    }
  }

  void submit() {
    if (_debounceTimer?.isActive == true) search();
  }

  void updateSearchSeries(bool value) {
    emit(state.copyWith(searchSeries: value));
    search();
  }

  void updateSearchBooks(bool value) {
    emit(state.copyWith(searchBooks: value));
    search();
  }

  Future<void> search() async {
    _debounceTimer?.cancel();
    if (state.keyword.isEmpty) return;
    emit(state.copyWith(status: SearchStatus.waiting));
    var query = state;
    // 输入和请求初期保留原列表。只允许当前请求切换到加载提示。
    final loading = Timer(const Duration(milliseconds: 200), () {
      if (isClosed || !identical(state, query)) return;
      emit(query.copyWith(status: SearchStatus.loading, searchVos: const []));
      query = state;
    });
    final requests = [
      if (query.searchSeries)
        _repo.searchSeries(query.keyword).then((result) => result.content.map(CommonCardVo.fromSeries).toList()),
      if (query.searchBooks)
        _repo.searchBooks(query.keyword).then((result) => CommonCardVo.fromBooks(result.content)),
    ];
    var failed = false;
    final results = await Future.wait(
      requests.map(
        (request) => request.catchError((Object _) {
          failed = true;
          return <CommonCardVo>[];
        }),
      ),
    );
    loading.cancel();
    if (isClosed || !identical(state, query)) return;
    final cards = results.expand((items) => items).toList();
    if (!failed || cards.isNotEmpty) {
      final previous = history.where((word) => word.toLowerCase() != query.keyword.toLowerCase());
      _box.put(_historyKey, [query.keyword, ...previous.take(9)]);
    }
    if (failed && cards.isNotEmpty) {
      SmartDialog.showNotify(msg: '部分搜索结果加载失败', notifyType: NotifyType.error);
    }
    emit(query.copyWith(searchVos: cards, status: failed && cards.isEmpty ? SearchStatus.failed : SearchStatus.idle));
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    return super.close();
  }
}
