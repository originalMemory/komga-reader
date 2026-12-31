import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'dart:async';

import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:komga_reader/browse/helper/recommendations.dart';
import 'package:komga_reader/browse/models/filter_vo.dart';
import 'package:komga_reader/browse/models/recommend_vo.dart';
import 'package:komga_reader/browse/views/common_card.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/event_util.dart';

part 'library_state.dart';

/// @author wuhb
/// @createdOn 2025/11/27
class LibraryCubit extends CommonCubit {
  StreamSubscription? _libraryUpdateSub;
  StreamSubscription? _bookPageDisposedSub;
  StreamSubscription? _switchLibrarySub;

  // 刷新重叠时重新加载全部栏目，避免后一张书卡覆盖前一次更新。
  Object? _request;
  String _libraryId;
  List<String> _libraryIds = [];

  LibraryCubit({String? initialLibraryId}) : _libraryId = initialLibraryId ?? '' {
    _libraryUpdateSub = EventUtil.listen<UpdateLibraryEvent>(
      onData: (event) {
        load();
      },
    );
    _bookPageDisposedSub = EventUtil.listen<BookPageDisposedEvent>(onData: _checkBookPageDisposed);
    _switchLibrarySub = EventUtil.listen<SwitchLibraryEvent>(onData: _handleSwitchLibrary);
  }

  void _handleSwitchLibrary(SwitchLibraryEvent event) {
    switchLibrary(event.libraryId);
  }

  @override
  Future<void> close() async {
    _libraryUpdateSub?.cancel();
    _bookPageDisposedSub?.cancel();
    _switchLibrarySub?.cancel();
    super.close();
  }

  @override
  Future load() async {
    if (!GlobalConstant.instance.isLogin) {
      emit(CommonEmpty(hintText: '未登录没有数据'));
      return;
    }
    final newLibraryIds = GlobalConstant.instance.libraries.map((library) => library.id).toList();
    if ((state is LibraryLoaded || state is Loading) && _libraryIds.equals(newLibraryIds)) {
      return;
    }

    _libraryIds = newLibraryIds;
    if (_libraryIds.isEmpty) {
      _request = null;
      _libraryId = '';
      emit(CommonEmpty(hintText: '没有可用的库，先去首页加载数据'));
      return;
    }

    final keepCurrent = _libraryIds.contains(_libraryId);
    if (!keepCurrent) _libraryId = _libraryIds.first;
    await loadRecommendVo(showLoading: !keepCurrent || state is! LibraryLoaded);
  }

  Future<void> switchLibrary(String libraryId) async {
    if (_libraryId == libraryId) return;
    _libraryId = libraryId;
    await loadRecommendVo(showLoading: true);
  }

  Future<IndicatorResult> loadRecommendVo({bool showLoading = false, BookPageDisposedEvent? reading}) async {
    if (_libraryId.isEmpty) return IndicatorResult.none;
    final libraryId = _libraryId;
    if (_request != null) reading = null;
    final request = _request = Object();
    if (showLoading) {
      emit(isDesktop ? LibraryLoaded(libraryId: libraryId, loading: true) : CommonLoading());
    }
    try {
      final previous = state.asOrNull<LibraryLoaded>();
      final vos = await loadRecommendations(
        [libraryId],
        previous: previous?.libraryId == libraryId ? previous!.recommendItemVos : const [],
        reading: reading,
      );
      if (isClosed || request != _request) return IndicatorResult.none;
      emit(LibraryLoaded(recommendItemVos: vos, libraryId: libraryId));
      return IndicatorResult.success;
    } catch (e) {
      if (isClosed || request != _request) return IndicatorResult.none;
      if (isDesktop && (showLoading || state.asOrNull<LibraryLoaded>()?.loading == true)) {
        emit(LibraryLoaded(libraryId: libraryId, failed: true));
      } else if (showLoading) {
        emit(CommonLoadError.any(e));
      }
      return IndicatorResult.fail;
    } finally {
      if (_request == request) _request = null;
    }
  }

  void _checkBookPageDisposed(BookPageDisposedEvent event) {
    if (_libraryId != event.book.libraryId) return;
    unawaited(loadRecommendVo(reading: event));
  }
}
