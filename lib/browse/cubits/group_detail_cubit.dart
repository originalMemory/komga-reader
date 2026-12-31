import 'package:collection/collection.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/browse/views/book_group.dart';
import 'package:komga_reader/browse/views/common_card.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/platform_value.dart';

class GroupLoaded extends CommonLoaded {
  final BookGroup group;
  final List<CommonCardVo> cards;
  final int page;
  final int size;
  final int totalPages;

  GroupLoaded(this.group, this.cards, this.page, this.size, this.totalPages);

  bool get hasMore => page + 1 < totalPages;

  @override
  List<Object?> get props => [group, cards, page, size, totalPages];
}

class GroupDetailCubit extends CommonCubit {
  final GroupKind kind;
  final String id;
  final _repo = KomgaRepo();
  Future<IndicatorResult>? _pending;

  GroupDetailCubit(this.kind, this.id);

  @override
  Future<IndicatorResult> load() {
    emit(CommonLoading());
    return refresh();
  }

  Future<IndicatorResult> refresh() async {
    while (_pending != null) {
      await _pending;
    }
    if (isClosed) return IndicatorResult.none;
    final current = state.asOrNull<GroupLoaded>();
    return _pending = _fetch(isDesktop ? current?.page ?? 0 : 0, current?.size ?? 20);
  }

  Future<IndicatorResult> changePage(int page, int size) {
    if (_pending != null || isClosed) return Future.value(IndicatorResult.none);
    return _pending = _fetch(page, size, state as GroupLoaded);
  }

  Future<IndicatorResult> _fetch(int page, int size, [GroupLoaded? previous]) async {
    try {
      final group =
          previous?.group ??
          (kind == GroupKind.collection
              ? BookGroup.collection(await _repo.getCollection(id))
              : BookGroup.readList(await _repo.getReadList(id)));
      var total = (group.ids.length + size - 1) ~/ size;
      // 移出末页最后一项后回到上一页。
      if (previous == null) page = total == 0 ? 0 : page.clamp(0, total - 1);
      final cards = <CommonCardVo>[if (!isDesktop) ...?previous?.cards];
      if (kind == GroupKind.collection) {
        final ids = group.ids.skip(page * size).take(size).toList();
        for (final batch in ids.slices(6)) {
          if (isClosed) return IndicatorResult.none;
          final series = await Future.wait(batch.map(_repo.getSeries));
          cards.addAll(series.map(CommonCardVo.fromSeries));
        }
      } else {
        var books = await _repo.getReadListBooks(id, page: page, size: size);
        if (page > 0 && page >= books.totalPages && isDesktop) {
          page = books.totalPages > 0 ? books.totalPages - 1 : 0;
          books = await _repo.getReadListBooks(id, page: page, size: size);
        }
        total = books.totalPages;
        cards.addAll(await CommonCardVo.fromBooks(books.content, readListId: id));
      }
      if (isClosed) return IndicatorResult.none;
      final loaded = GroupLoaded(group, cards, page, size, total);
      emit(loaded);
      return previous != null && !loaded.hasMore ? IndicatorResult.noMore : IndicatorResult.success;
    } catch (e) {
      if (isClosed) return IndicatorResult.none;
      if (state is GroupLoaded) {
        SmartDialog.showNotify(msg: '加载${kind.label}失败，请重试', notifyType: NotifyType.error);
      } else {
        emit(CommonLoadError.any(e));
      }
      return IndicatorResult.fail;
    } finally {
      _pending = null;
    }
  }
}
