import 'package:easy_refresh/easy_refresh.dart';
import 'package:material_ui/material_ui.dart' show DateUtils;
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/db/read_record_dao.dart';
import 'package:equatable/equatable.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';

import 'dart:async';

part 'read_record_state.dart';

class ReadRecordCubit extends CommonCubit {
  final ReadRecordDao _readRecordDao = DriftDB.instance.readRecordDao;
  final _bookInfoDao = DriftDB.instance.bookInfoDao;
  static const int _pageSize = 100;
  static const int _minVisibleItems = 12;
  ReadRecordLoaded? _page;
  int _offset = 0;
  int _request = 0;
  bool _loading = false;
  late final StreamSubscription _updateSub;

  ReadRecordCubit() {
    _updateSub = EventUtil.listen<UpdateReadRecordEvent>(onData: (_) => _load(refresh: true, target: _offset));
  }

  @override
  Future<void> close() async {
    await _updateSub.cancel();
    await super.close();
  }

  @override
  Future<IndicatorResult> load() => _load(refresh: true);

  Future<IndicatorResult> loadMore() => _load(refresh: false);

  Future<IndicatorResult> _load({required bool refresh, int target = 0}) async {
    if (!refresh && _loading) return IndicatorResult.none;
    if (!refresh && _page?.hasMore != true) return IndicatorResult.noMore;
    final request = ++_request;
    _loading = true;
    try {
      var offset = refresh ? 0 : _offset;
      final items = refresh ? <ReadRecordItem>[] : List.of(_page!.records);
      final initialCount = items.length;
      bool hasMore;
      do {
        final records = await _readRecordDao.getPage(offset: offset, limit: _pageSize);
        final books = await _bookInfoDao.getByBookIds(records.map((record) => record.bookId).toSet());
        if (isClosed || request != _request) return IndicatorResult.none;
        for (final record in records) {
          ReadRecordItem.append(items, record, books[record.bookId]?.displayTitle ?? '未知图书');
        }
        offset += records.length;
        hasMore = records.length == _pageSize;
      } while (hasMore && (offset < target || items.length - initialCount < _minVisibleItems));
      _offset = offset;
      final page = ReadRecordLoaded(records: items, hasMore: hasMore);
      _page = page;
      emit(page);
      return !refresh && !hasMore ? IndicatorResult.noMore : IndicatorResult.success;
    } catch (e) {
      if (isClosed || request != _request) return IndicatorResult.none;
      if (_page == null) {
        emit(CommonLoadError.any(e));
      } else {
        emit(CommonNotify.error('加载阅读记录失败'));
      }
      return IndicatorResult.fail;
    } finally {
      if (request == _request) _loading = false;
    }
  }
}
