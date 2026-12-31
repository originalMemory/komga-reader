import 'dart:async';
import 'dart:convert';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:komga_reader/browse/helper/recommendations.dart';
import 'package:komga_reader/browse/models/recommend_vo.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/browse/views/common_card.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/model/book.dart';

part 'home_state.dart';

class HomeCubit extends CommonCubit {
  final KomgaRepo _repo = KomgaRepo();
  StreamSubscription? _loginSub;
  StreamSubscription? _bookPageDisposedSub;
  // 刷新重叠时重新加载全部栏目，避免后一张书卡覆盖前一次更新。
  Object? _request;
  List<RecommendItemVo> _recommendItemVos = [];
  HomeCubit() : super() {
    _loginSub = EventUtil.listen<KomgaLoginEvent>(
      onData: (event) {
        load();
      },
    );
    _bookPageDisposedSub = EventUtil.listen<BookPageDisposedEvent>(
      onData: (event) {
        if (state case HomeLoaded(offline: true)) return;
        if (GlobalConstant.instance.isLogin) refresh(showLoading: false, reading: event);
      },
    );
  }

  @override
  Future<void> close() async {
    _loginSub?.cancel();
    _bookPageDisposedSub?.cancel();
    super.close();
  }

  @override
  Future load() async {
    if (!GlobalConstant.instance.isLogin) {
      emit(CommonEmpty(hintText: '未登录没有数据'));
      return;
    }
    final cached = await _loadCache();
    if (isClosed) return;
    _recommendItemVos = cached;
    if (cached.isNotEmpty) emit(HomeLoaded(recommendItemVos: cached));
    await refresh(showLoading: cached.isEmpty);
  }

  Future<List<RecommendItemVo>> _loadCache() async {
    try {
      final cached = GlobalConstant.instance.commonBox.get(GlobalConstant.homeRecommendationsKey) as String?;
      if (cached == null) return [];
      final data = jsonDecode(cached) as Map<String, dynamic>;
      return await Future.wait(RecommendType.values.map((type) async {
        final entries = (data[type.name] as List).cast<Map<String, dynamic>>();
        final cards = type.isSeries
            ? entries.map((json) => CommonCardVo.fromSeries(Series.fromJson(json))).toList()
            : await CommonCardVo.fromBooks(entries.map(Book.fromJson).toList());
        return RecommendItemVo(type: type, cards: cards);
      }));
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCache() => GlobalConstant.instance.commonBox.put(
    GlobalConstant.homeRecommendationsKey,
    jsonEncode({
      for (final item in _recommendItemVos)
        item.type.name: item.cards.map((card) => card.data).toList(),
    }),
  );

  Future<IndicatorResult> refresh({required bool showLoading, BookPageDisposedEvent? reading}) async {
    if (_request != null || GlobalConstant.instance.libraries.isEmpty) reading = null;
    final request = _request = Object();
    final loginInfo = GlobalConstant.instance.loginInfo;
    if (showLoading) {
      emit(CommonLoading());
    }
    try {
      if (reading == null) {
        final libraries = await _repo.getLibraries();
        if (isClosed || request != _request || GlobalConstant.instance.loginInfo != loginInfo) return IndicatorResult.none;
        GlobalConstant.instance.libraries = libraries;
        EventUtil.fire(UpdateLibraryEvent());
      }
      final libraryIds = GlobalConstant.instance.libraries.map((library) => library.id).toList();

      final items = await loadRecommendations(libraryIds, previous: _recommendItemVos, reading: reading);
      if (isClosed || request != _request || GlobalConstant.instance.loginInfo != loginInfo) return IndicatorResult.none;
      _recommendItemVos = items;
      emit(HomeLoaded(recommendItemVos: _recommendItemVos));
      await _saveCache();
      return IndicatorResult.success;
    } catch (e) {
      if (isClosed || request != _request || GlobalConstant.instance.loginInfo != loginInfo) return IndicatorResult.none;
      if (reading == null) {
        emit(HomeLoaded(recommendItemVos: _recommendItemVos, offline: true));
      }
      return IndicatorResult.fail;
    } finally {
      if (_request == request) _request = null;
    }
  }
}
