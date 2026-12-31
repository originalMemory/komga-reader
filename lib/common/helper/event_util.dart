import 'dart:async';

import 'package:event_bus/event_bus.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/model/book.dart';

/// @author illusion
/// @createdOn 2021/03/26

class EventUtil {
  EventUtil._();

  static final _eventBus = EventBus();

  static void fire(IEvent broadcast) {
    _eventBus.fire(broadcast);
  }

  static StreamSubscription<T> listen<T extends IEvent>({required Function(T event) onData}) {
    return _eventBus.on<T>().listen(onData);
  }
}

abstract class IEvent {
  const IEvent();
}

class KomgaLoginEvent extends IEvent {
  const KomgaLoginEvent();
}

class UpdateReadRecordEvent extends IEvent {
  const UpdateReadRecordEvent();
}

class UpdateLibraryEvent extends IEvent {
  const UpdateLibraryEvent();
}

class SeriesUpdatedEvent extends IEvent {
  final Series series;
  const SeriesUpdatedEvent(this.series);
}

/// 阅读器已切换图书，独立于稍后完成的进度上报。
class ReaderContinuedEvent extends IEvent {
  final String fromId;
  final String toId;
  final ({String id, String name})? readList;
  const ReaderContinuedEvent(this.fromId, this.toId, {this.readList});
}

class BookPageDisposedEvent extends IEvent {
  final Book book;
  final double? progress;
  BookPageDisposedEvent(this.book, {this.progress});

  String get bookId => book.id;

  // 多个页面监听同一次退出，只在需要时获取一次最新数据。
  late final Future<Book> updatedBook = KomgaRepo().getBook(bookId);
  late final Future<Series> updatedSeries = KomgaRepo().getSeries(book.seriesId);
}

class NovelReadConfigChangedEvent extends IEvent {
  const NovelReadConfigChangedEvent();
}

/// 切换库事件
class SwitchLibraryEvent extends IEvent {
  final String libraryId;
  const SwitchLibraryEvent({required this.libraryId});
}
