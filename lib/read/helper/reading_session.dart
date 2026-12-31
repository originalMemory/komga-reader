import 'package:komga_reader/common/db/local_reading.dart';
import 'dart:async';

import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/komga_progress_reporter.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/title_bar.dart';

mixin ReadingSession {
  LocalReading? get local;
  String get localResource;
  static ReadingSession? _activeLocal;
  Timer? _timer;

  static Future<void> flushLocal() async {
    await _activeLocal?._flushLocal();
  }

  void _saveLocal() {
    if (_activeLocal == this) local!.save(recordPosition, recordChapter, localResource, readingProgress);
  }

  Future<void> _flushLocal() async {
    while (_turn != null) {
      await _turn;
    }
    _saveLocal();
  }

  Future<void> _finishLocal() async {
    _timer?.cancel();
    await _flushLocal();
    if (_activeLocal == this) _activeLocal = null;
  }

  Book? get book;
  bool get incognito;
  ReadCountType get countType;
  late final readingSpeed = DriftDB.instance.readRecordDao.recentSpeed(countType);
  String get recordPosition;
  String? get recordChapter => null;
  bool get isAtEnd;
  Map<String, dynamic>? get positionReport;
  double get readingProgress;

  Future<void> _reportProgress(DateTime endedAt) async {
    final report = isAtEnd ? <String, dynamic>{'completed': true} : positionReport;
    if (report == null) return;
    final pending = await KomgaProgressReporter.enqueue(bookId: book!.id, data: report, endedAt: endedAt);
    _network = pending.attempted;
  }

  ({DateTime time, ReadingStartReason reason, String position, String? chapter})? _start;
  Future<void>? _saving;
  Future<void>? _turn;
  bool _separate = false;
  Future<void> _network = Future.value();
  double? _savedProgress;
  bool _ready = false;
  bool _paused = false;
  bool _finished = false;
  int _count = 0;
  bool _lastPageCounted = false;
  bool _turned = false;
  String? _account;

  // 只跟踪已经确认的翻页，不等待手指松开或动画播放完。
  void trackTurn(Future<void> turn) {
    if (!isDesktop || (!_ready && local == null)) return;
    _turn = turn;
    turn.whenComplete(() {
      if (_turn == turn) _turn = null;
    });
  }

  void didTurnPage() {
    if (_start != null) _turned = true;
  }

  void countPage(int length, {bool last = false}) {
    if (_start == null) return;
    if (!_lastPageCounted) _count += length;
    _lastPageCounted = last;
  }

  void startRecord() {
    if (_finished) return;
    if (isDesktop) WindowCaption.beforeClose = onWindowClose;
    if (incognito && local == null) return;
    _separate = ReaderWindow.open;
    if (_separate) {
      ReaderWindow.focused.addListener(_windowFocus);
      _paused = !ReaderWindow.focused.value;
    }
    if (local != null) {
      _activeLocal = this;
      _saveLocal();
      _timer = Timer.periodic(const Duration(seconds: 10), (_) => _saveLocal());
      return;
    }
    _account = GlobalConstant.instance.accountKey;
    _ready = true;
    if (!_paused) _begin(ReadingStartReason.manualEnter);
  }

  void _begin(ReadingStartReason reason) {
    if (_start != null || _account != GlobalConstant.instance.accountKey) return;
    _count = 0;
    _turned = false;
    _start = (time: DateTime.now(), reason: reason, position: recordPosition, chapter: recordChapter);
  }

  Future<void> _endSegment(ReadingEndReason reason) async {
    final start = _start;
    if (start == null) return _saving;
    // 时间截止在失焦时，页码和字数等正在进行的翻页提交后再取。
    final now = DateTime.now();
    while (_turn != null) {
      await _turn;
    }
    if (_start != start) return _saving;
    _start = null;
    if (_account != GlobalConstant.instance.accountKey) return _saving;
    if (_turned || now.difference(start.time) >= Duration(seconds: GlobalConstant.instance.minimumReadingSeconds)) {
      _savedProgress = readingProgress;
      _saving = Future.wait([
        _reportProgress(now),
        DriftDB.instance.readRecordDao.insert(
          bookId: book!.id,
          countType: countType,
          readCount: _count,
          startAt: start.time,
          startReason: start.reason,
          startPosition: start.position,
          startPositionName: start.chapter,
          endAt: now,
          endReason: reason,
          endPosition: recordPosition,
          endPositionName: recordChapter,
        ),
      ]);
    } else if (_count > 0) {
      // 短段内计入的末页没有落盘，恢复后仍可重新计数。
      _lastPageCounted = false;
    }
    // 等待翻页期间可能已经恢复焦点。
    if (!_paused && !_finished) _begin(ReadingStartReason.backForeground);
    await _saving;
  }

  void _windowFocus() => _setActive(ReaderWindow.focused.value);

  void _setActive(bool active) {
    _paused = !active;
    if (!active) {
      _saveLocal();
      unawaited(_endSegment(ReadingEndReason.enterBackground));
    } else if (_ready && !_finished) {
      _begin(ReadingStartReason.backForeground);
    }
  }

  // 独立阅读只跟随自身焦点，主窗口激活不代表恢复阅读。
  void onAppPaused() {
    if (!_separate) _setActive(false);
  }

  void onAppResumed() {
    if (!_separate) _setActive(true);
  }

  Future<void> onWindowClose() async {
    _finished = true;
    if (local != null) await _finishLocal();
    if (_ready) await _endSegment(ReadingEndReason.manualReturn);
  }

  Future<void> finishReading() async {
    _finished = true;
    if (_separate) ReaderWindow.focused.removeListener(_windowFocus);
    BookAgent.readerDisposed();
    // 换书时不要移除新阅读页的回调。
    if (WindowCaption.beforeClose == onWindowClose) WindowCaption.beforeClose = null;
    if (local != null) await _finishLocal();
    if (!_ready) return;
    await _endSegment(ReadingEndReason.manualReturn);
    if (_saving != null) EventUtil.fire(const UpdateReadRecordEvent());
    final event = BookPageDisposedEvent(book!, progress: _savedProgress);
    unawaited(
      _network.then((_) {
        if (_account == GlobalConstant.instance.accountKey) EventUtil.fire(event);
      }),
    );
  }
}
