import 'dart:async';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/db/read_bookmark_dao.dart';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/read/views/epub_link.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:komga_reader/read/views/web_selection_menu.dart';
import 'package:komga_reader/read/views/bookmark_ribbon.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:komga_reader/read/cubits/epub_reader_web_cubit.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/models/epub_chapter_format_vo.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/models/epub_search.dart';
import 'package:komga_reader/read/models/novel_read_config.dart';
import 'package:komga_reader/read/utils/book_layout.dart';

class ChapterWebView extends StatefulWidget {
  final EpubChapterWebVo vo;
  final bool hasBookmark;
  final bool overlay;
  final BookLayout? layout;
  final EpubWebStyle webStyle;
  final EpubReaderWebCubit cubit;
  final ValueChanged<String> onKey;
  final VoidCallback onShowOverlay;

  const ChapterWebView({
    super.key,
    required this.vo,
    required this.hasBookmark,
    required this.overlay,
    required this.layout,
    required this.webStyle,
    required this.cubit,
    required this.onKey,
    required this.onShowOverlay,
  });

  @override
  State<ChapterWebView> createState() => ChapterWebViewState();
}

typedef _Rendered = ({EpubReaderIndex index, int length, bool saved});

enum _Stage { shell, loading, updating, warming, ready, shellError, chapterError }

class ChapterWebViewState extends State<ChapterWebView> {
  _Stage _stage = _Stage.shell;
  int _request = 0;
  int? _renderedChapter;
  EpubSearchHit? _searchHit;
  EpubChapterWebVo? _failedTurn;
  final _pageKey = GlobalKey();
  _Rendered? _preview;
  bool _hasMedia = false;
  bool _playing = false;
  ui.Image? _cover;
  Timer? _idle;
  Completer<bool>? _afterWarm;
  ui.Image? _current;
  final _adjacent = <bool, ui.Image>{};
  bool _forward = true;
  Object? _cachedBookmarks;
  late InAppWebViewController controller;

  bool get _hasShell => _stage != _Stage.shell && _stage != _Stage.shellError;

  EpubReaderIndex get index => widget.vo.index;
  EpubReaderWebCubit get _cubit => widget.cubit;

  final _selection = WebSelectionMenu();
  bool get interceptPageTurn => (_stage != _Stage.ready && _stage != _Stage.warming) || _selection.active;

  @override
  void dispose() {
    ReaderWindow.focused.removeListener(_syncTextureRate);
    _clearCache();
    _cover?.dispose();
    _selection.dispose();
    super.dispose();
  }

  void _clearCache() {
    _idle?.cancel();
    _current?.dispose();
    _current = null;
    for (final image in _adjacent.values) {
      image.dispose();
    }
    _adjacent.clear();
  }

  void _schedule() {
    _idle?.cancel();
    // WebView2 的纹理可能晚于 DOM 刷新，空闲时切到邻页再恢复会短暂露出邻页。
    // Windows 只缓存实际翻过的页面，章节 HTML 仍由 _accept 预取。
    if (_playing || widget.overlay || Platform.isWindows || (isDesktop && !_spread)) return;
    final page = _cubit.curIndex;
    if ((page.page + 1 < page.totalPage && !_adjacent.containsKey(true)) ||
        (page.page > 0 && !_adjacent.containsKey(false))) {
      _idle = Timer(const Duration(milliseconds: 500), _warm);
    }
  }

  Future<void> _warm() async {
    if (interceptPageTurn || _cover != null || _selection.isShown || ModalRoute.of(context)?.isCurrent == false) return;
    final id = ++_request;
    try {
      for (final forward in [true, false]) {
        if (_adjacent.containsKey(forward)) continue;
        final target = _cubit.adjacent(forward);
        if (target == null || target.index.chapter != index.chapter) continue;
        if (_cover == null) {
          final current = await _currentFrame(id);
          if (current == null) return;
          setState(() {
            _cover = current;
            _stage = _Stage.warming;
          });
        }
        final result = await _render(id, target, turn: true);
        if (result == null) return;
        if (!await _saveFrame(id, forward, result) || _afterWarm != null) break;
      }
    } catch (_) {
      // 预取失败时由 finally 恢复当前页。
    } finally {
      // 预取不能调用 _accept，否则会更新阅读位置和统计。
      if (mounted && id == _request && _cover != null) {
        await _showPage(restore: true, turn: true);
      }
      _afterWarm?.complete(mounted && _stage == _Stage.ready);
      _afterWarm = null;
    }
  }

  Future<ui.Image?> _currentFrame(int id) async {
    // 翻页缓存只含透明正文和书签，纸面始终由阅读器单独绘制。
    if (_cachedBookmarks != _cubit.bookmarks) _clearCache();
    if (_current != null) return _current!.clone();
    _cachedBookmarks = _cubit.bookmarks;
    final image = await _capturePage();
    if (!mounted || id != _request) {
      image.dispose();
      return null;
    }
    _current = image;
    return image.clone();
  }

  int _frameTag = 0;
  MethodChannel get _windowsView => MethodChannel('com.pichillilorenzo/custom_platform_view_${controller.platform.id}');

  // 失焦后主窗口恢复实时绘制，限制 WebView2 带动两个视图同时重绘的频率。
  // 只限制外部纹理，Flutter 翻页动画仍跟随屏幕刷新率。
  void _syncTextureRate() {
    if (ReaderWindow.open) {
      unawaited(_windowsView.invokeMethod<void>('setFpsLimit', ReaderWindow.focused.value ? 0 : 30));
    }
  }

  Future<bool> _awaitTexture(int id) async {
    final channel = _windowsView;
    // 窗口最小化时可能停帧，限时后改用 WebView2 原生截图，不缓存未核对的纹理。
    const limit = Duration(milliseconds: 200);
    final clock = Stopwatch()..start();
    while (mounted && id == _request && clock.elapsed < limit) {
      final frame = await channel.invokeMethod<int>('awaitWebFrame').timeout(limit - clock.elapsed, onTimeout: () => null);
      if (frame == _frameTag) return true;
      if (frame == null || frame < 0) break;
    }
    return false;
  }

  Future<bool> _saveFrame(int id, bool forward, _Rendered result) async {
    var native = false;
    if (_spread && !_texture) {
      // WKWebView 双栏的书签随截图合成，无需先刷新视图。
      _preview = result;
    } else {
      setState(() => _preview = result);
      // 书签重绘和 WebView2 纹理更新并行，二者就绪后再截取整个跨页。
      final painted = ReaderWindow.endOfFrame;
      if (Platform.isWindows && _spread) native = !await _awaitTexture(id);
      await painted;
      if (!mounted || id != _request) return false;
    }
    final image = await _capturePage(native: native);
    if (!mounted || id != _request) {
      image.dispose();
      return false;
    }
    _adjacent[forward] = image;
    return true;
  }

  (Brightness, Size, double, BookTheme)? _appearance;
  bool get _spread => widget.layout?.spread == true;

  WebUri get _url => WebUri('${_cubit.server.url}${isDesktop ? "?desktop" : ""}');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appearance = (
      Theme.brightnessOf(context),
      MediaQuery.sizeOf(context),
      MediaQuery.devicePixelRatioOf(context),
      BookTheme.of(context),
    );
    if (_appearance == appearance) return;
    _appearance = appearance;
    if (_hasShell) _showPage();
  }

  Future<Set<String>> previousImages() async {
    if (_stage == _Stage.warming && !await _waitForWarm()) return {};
    if (_stage != _Stage.ready) return {};
    final value = await controller.evaluateJavascript(source: 'JSON.stringify(window.previousImages())');
    return Set<String>.from(jsonDecode(value as String));
  }

  Future<Map<String, dynamic>?> screenBookmark({bool boundary = false}) async {
    if (_stage == _Stage.warming && !await _waitForWarm()) return null;
    if (_stage != _Stage.ready) return null;
    final id = _request;
    final value = await controller.evaluateJavascript(source: 'JSON.stringify(window.quickBookmark($boundary))');
    if (!mounted || id != _request || value == null) return null;
    return jsonDecode(value as String);
  }

  Future<void> quickBookmark() async {
    final mark = await screenBookmark();
    if (mark != null) await _cubit.addBookMark(mark['content'], locator: mark['locator'], kind: 'bookmark');
  }

  @override
  void didUpdateWidget(ChapterWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_hasShell) return;
    final old = oldWidget.vo;
    final reflow = oldWidget.webStyle != widget.webStyle;
    final notesChanged = old.index.chapter == index.chapter && !old.notes.equals(widget.vo.notes);
    if (reflow || notesChanged) {
      _showPage();
    } else if (_current != null && _cachedBookmarks != _cubit.bookmarks) {
      _clearCache();
      _schedule();
    } else if (oldWidget.overlay != widget.overlay) {
      _schedule();
    }
  }

  Future<_Rendered?> _render(
    int id,
    EpubChapterWebVo vo, {
    bool turn = false,
    bool restore = false,
    String? anchor,
    EpubSearchHit? hit,
    String? bookmark,
  }) async {
    _selection.clear();
    await ReaderWindow.endOfFrame;
    if (!mounted || id != _request) return null;
    // 双栏书脊顶部的透明度随正文一起提交。WebView2 可能连续发来多帧旧画面。
    final stamp = Platform.isWindows && _spread;
    if (stamp) _frameTag = _frameTag % 8 + 1;
    final request = {
      'page': vo.index.page,
      if (stamp) 'frameTag': _frameTag,
      if (!turn) ...{
        'path': vo.path,
        'previousTotal': vo.index.totalPage,
        'book': widget.layout != null,
        'columns': _spread ? 2 : 1,
        if (_spread) 'columnGap': widget.layout!.gap,
        'anchor': ?anchor,
        if (hit != null) 'search': {'content': hit.content, 'locator': hit.locator},
        'initialAnchor': ?_cubit.initialAnchor,
        'returnOffset': ?vo.index.webOffset,
        'style': widget.webStyle.toJsJson(),
        'dark': _appearance!.$1 == Brightness.dark,
        'theme': _appearance!.$4.name,
        'notes': vo.notes,
        'target': ?(bookmark ?? _cubit.initialBookmark?.uuid),
      },
    };
    final response = await controller.callAsyncJavaScript(
      functionBody: stamp
          ? '''const page = await window.renderPage(request);
               if (!page || page.link) return page;
               const ink = 'rgba(0,0,0,' + (request.frameTag / 255) + ')';
               document.documentElement.style.background = 'linear-gradient(' + ink + ',' + ink + ') center top / 4px 2px no-repeat';
               return page;'''
          : Platform.isIOS
          ? '''const page = await window.renderPage(request);
               if (!page?.link) await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
               return page;'''
          : 'return await window.renderPage(request);',
      arguments: {'request': request},
    );
    if (!mounted || id != _request) return null;
    final data = response?.value as Map?;
    if (data == null) throw StateError('章节渲染失败: ${response?.error}');
    if (data['glossaries'] case final List paths) {
      final base = Uri(path: '/${_cubit.manifest.readingOrder[vo.index.chapter].resourcePath}');
      for (final href in paths) {
        _cubit.extractor.registerGlossary(base, href as String);
      }
    }
    if (data['link'] != null) {
      if (data['link'] == 'note') {
        final path = _cubit.manifest.readingOrder[vo.index.chapter].resourcePath;
        showEpubNote(context, _cubit.extractor.noteText(path, anchor!));
      } else if (bookmark != null) {
        ReaderWindow.notice('未找到书签原文', type: NotifyType.failure);
      } else if (_cubit.initialBookmark != null) {
        _cubit.initialPositionMissing();
      } else if (hit != null) {
        ReaderWindow.notice('未找到搜索原文', type: NotifyType.failure);
      } else {
        missingEpubLink();
      }
      return null;
    }
    final offset = (data['offset'] as num).toInt();
    final length = (data['length'] as num).toInt();
    if (_cubit.restoringHistory && (vo.index.webOffset ?? 0) > offset + length) {
      _cubit.initialPositionMissing();
      return null;
    }
    _hasMedia = data['hasMedia'] == true;
    if (Platform.isAndroid) {
      await const MethodChannel('komga/reader').invokeMethod<void>('awaitWebFrame', controller.platform.id);
      if (!mounted || id != _request) return null;
    } else if (stamp && (_cover == null || restore)) {
      // 打开、定位和取消翻页时，等真实画面就绪后再允许截取当前页。
      await _awaitTexture(id);
      if (!mounted || id != _request) return null;
    }
    final page = EpubReaderIndex(
      chapter: vo.index.chapter,
      page: (data['page'] as num).toInt(),
      totalPage: (data['total'] as num).toInt(),
      // 重排后保留原始锚点，只有真正翻页才使用新的屏首。
      webOffset: vo.index.webOffset ?? offset,
    );
    return (
      index: page,
      length: length,
      saved: data['saved'] as bool,
    );
  }

  void _releaseCover() {
    _cover?.dispose();
    _cover = null;
    _preview = null;
  }

  void _pageReady(_Rendered result, {required bool turn}) {
    if (turn) _searchHit = null;
    _renderedChapter = result.index.chapter;
    _cubit.pageReady(result.index, length: result.length, saved: result.saved, turn: turn);
  }

  void _pauseMedia() {
    if (!_playing) return;
    _playing = false;
    controller.evaluateJavascript(source: 'window.pauseMedia()');
  }

  void _accept(_Rendered result, {bool turn = false}) {
    // 预热和取消翻页不会提交新页，保留当前播放。
    if (result.index != _cubit.curIndex) _pauseMedia();
    setState(() {
      _stage = _Stage.ready;
      _releaseCover();
    });
    final page = result.index;
    _failedTurn = null;
    _pageReady(result, turn: turn);
    _schedule();
    final paths = _cubit.server.chapters;
    final next = page.chapter + (page.page == page.totalPage - 1 ? 1 : -1);
    if ((page.page == 0 || page.page == page.totalPage - 1) && next >= 0 && next < paths.length) {
      controller.evaluateJavascript(source: 'window.preloadChapter(${jsonEncode(paths[next])})');
    }
  }

  void turnPage(bool forward) {
    final target = _cubit.adjacent(forward);
    if (target != null) _cubit.trackTurn(_showPage(target: target));
  }

  Future<void> _showPage({
    bool turn = false,
    bool restore = false,
    EpubChapterWebVo? target,
  }) async {
    final id = ++_request;
    if (!restore) _clearCache();
    final vo = target ?? widget.vo;
    final sameChapter = _renderedChapter == vo.index.chapter;
    final loading = !_hasShell || _stage == _Stage.chapterError || (!isDesktop && _cover == null && !sameChapter);
    _renderedChapter = null;
    setState(() {
      _preview = null;
      if (!restore || _stage != _Stage.warming) _stage = loading ? _Stage.loading : _Stage.updating;
    });
    try {
      final result = await _render(
        id, vo,
        turn: turn || (target != null && sameChapter),
        restore: restore,
        hit: target == null ? _searchHit : null,
      );
      if (result == null) return;
      if (restore) {
        _renderedChapter = result.index.chapter;
        setState(() {
          _stage = _Stage.ready;
          _releaseCover();
        });
      } else {
        _accept(result, turn: target != null);
      }
    } catch (error) {
      if (kDebugMode) debugPrint('章节渲染失败: $error');
      if (mounted && id == _request) {
        setState(() {
          _releaseCover();
          _failedTurn = target;
          _stage = _Stage.chapterError;
        });
      }
    }
  }

  Future<bool> _waitForWarm() => (_afterWarm ??= Completer<bool>()).future;

  Future<bool> prepareTurn(
    bool forward,
    void Function(ui.Image current, ui.Image target, bool cached) onStart,
    ValueChanged<ui.Image> onTarget,
    bool Function() takeNext,
  ) async {
    _idle?.cancel();
    if (_stage == _Stage.warming && !await _waitForWarm()) return false;
    final target = _cubit.adjacent(forward);
    if (target == null) return false;
    final id = ++_request;
    _forward = forward;
    try {
      final current = await _currentFrame(id);
      if (current == null) return false;
      setState(() => _cover = current);
      // 命中时两张快照一起交给动画，真实网页在遮罩下同步切换。
      final cached = _adjacent[forward];
      onStart(current.clone(), cached?.clone() ?? _emptyFrame(current), cached != null);
      var result = await _render(id, target, turn: target.index.chapter == _cubit.curIndex.chapter);
      // 同章连翻只截最后一屏，中间页照常计数。跳过后旧图不再是相邻页。
      while (result != null &&
          cached == null &&
          (forward ? result.index.page + 1 < result.index.totalPage : result.index.page > 0) &&
          takeNext()) {
        _clearCache();
        _pageReady(result, turn: true);
        result = await _render(id, _cubit.adjacent(forward)!, turn: true);
      }
      if (result == null) return false;
      if (cached == null) {
        if (!await _saveFrame(id, forward, result)) return false;
        onTarget(_adjacent[forward]!.clone());
      } else {
        _preview = result;
      }
      return true;
    } catch (error) {
      if (mounted && id == _request) {
        cancelTurn();
        if (kDebugMode) debugPrint('网页翻页失败: $error');
        ReaderWindow.notice('翻页失败，请重试', type: NotifyType.failure);
      }
      return false;
    }
  }

  // 目标页尚未就绪时只露出底层纸面。双栏网格需要前后两张图尺寸一致。
  ui.Image _emptyFrame(ui.Image current) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(_spread ? current.width : 1, _spread ? current.height : 1);
    picture.dispose();
    return image;
  }

  void commitTurn() {
    final result = _preview;
    if (result == null) return;
    _adjacent.remove(!_forward)?.dispose();
    if (_current != null) _adjacent[!_forward] = _current!;
    _current = _adjacent.remove(_forward);
    _cachedBookmarks = _cubit.bookmarks;
    _accept(result, turn: true);
  }

  void cancelTurn() {
    if (_afterWarm != null) {
      _afterWarm!.complete(false);
      _afterWarm = null;
      return;
    }
    if (_cover == null) {
      // 当前页截图尚未返回，网页还没移动。
      _request++;
      return;
    }
    _showPage(restore: true, turn: _preview?.index.chapter == index.chapter).then((_) {
      if (mounted) _schedule();
    });
  }

  void _retry() {
    if (_hasShell) {
      _showPage(target: _failedTurn);
    } else {
      controller.loadUrl(urlRequest: URLRequest(url: _url));
    }
  }

  // Android 原生播放控件可能吞掉 DOM 触摸事件，在拖动开始前判断落点。
  Future<bool>? hitsMedia(Offset point) {
    if (!_hasMedia) return null;
    final local = point - Offset(_padding.left, _padding.top);
    return controller.evaluateJavascript(
      source: '!!document.elementFromPoint(${local.dx}, ${local.dy})?.closest("audio,video")',
    ).then((value) => value == true);
  }

  Future<bool> handleTap(Offset point) async {
    if (_stage == _Stage.warming) return true;
    if (_selection.dismissHighlight()) return true;
    final local = point - Offset(_padding.left, _padding.top);
    final id = _request;
    final payload = await controller.evaluateJavascript(source: 'window.readerTap(${local.dx}, ${local.dy})') as String?;
    if (!mounted || id != _request) return true;
    if (payload == null) return false;
    if (payload.isNotEmpty) await _openLink(payload);
    return true;
  }

  Future<void> _openLink(String payload) {
    final data = jsonDecode(payload);
    _pauseMedia();
    if (data['images'] case final List images) {
      return openWebImages(context, _cubit.extractor, images, data['initial'], (index) async {
        final src = await controller.evaluateJavascript(source: 'window.readerInlineImage($index)') as String?;
        return src == null ? null : UriData.parse(src).contentAsBytes();
      });
    }
    return openEpubLink(context, _cubit, (href: data['href'], note: data['note'], glossary: data['glossary']), jumpToLink);
  }

  Future<void> jumpToLink(int chapter, String anchor, {EpubMove move = EpubMove.jump}) =>
      _navigate(EpubReaderIndex(chapter: chapter, page: 0, totalPage: 0), anchor: anchor, move: move);

  Future<void> selectBookmark(int chapter, String uuid) => _navigate(
    EpubReaderIndex(chapter: chapter, page: 0, totalPage: 0),
    bookmark: _cubit.bookmarks.firstWhere((mark) => mark.uuid == uuid).location == null ? null : uuid,
  );

  Future<void> restorePosition(EpubReaderIndex target, EpubMove move) => _navigate(target, move: move);

  Future<void> jumpToSearch(EpubSearchHit hit) =>
      _navigate(EpubReaderIndex(chapter: hit.chapter, page: 0, totalPage: 0), hit: hit);

  Future<void> _navigate(
    EpubReaderIndex target, {
    EpubMove move = EpubMove.jump,
    String? anchor,
    String? bookmark,
    EpubSearchHit? hit,
  }) async {
    if (_stage == _Stage.warming && !await _waitForWarm()) return;
    if (_stage != _Stage.ready && _stage != _Stage.chapterError) {
      ReaderWindow.notice(_stage == _Stage.shellError ? '请先重新加载阅读器' : '页面加载中，请稍后再试');
      return;
    }
    final previousStage = _stage;
    final id = ++_request;
    _idle?.cancel();
    setState(() => _stage = _Stage.updating);
    try {
      // 等目标确认可用后再提交阅读位置，失败或显示脚注都留在原页。
      final result = await _render(id, _cubit.pageFor(target), anchor: anchor, hit: hit, bookmark: bookmark);
      if (!mounted || id != _request) return;
      if (result == null) {
        setState(() => _stage = previousStage);
        if (previousStage == _Stage.ready) _schedule();
        return;
      }
      _clearCache();
      if (index.webOffset != null) _cubit.commitMove(move, result.index);
      _accept(result, turn: true);
      _searchHit = hit;
    } catch (_) {
      if (!mounted || id != _request) return;
      missingEpubLink();
      await _showPage(restore: true);
    }
  }

  EdgeInsets get _padding =>
      widget.layout?.padding(web: true, top: MediaQuery.paddingOf(context).top) ??
      EdgeInsets.only(
        top: widget.webStyle.marginTop + MediaQuery.paddingOf(context).top,
        bottom: widget.webStyle.marginBottom + BookLayout.bottomStatusBarHeight,
        left: widget.webStyle.marginSide,
        right: widget.webStyle.marginSide,
      );

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return Stack(
      children: [
        // 预取时实页继续在屏外绘制，避免透明快照透出另一页文字。
        FractionalTranslation(
          translation: _cover == null ? Offset.zero : const Offset(0, 1),
          child: RepaintBoundary(
            key: _pageKey,
            child: Listener(
              onPointerDown: (_) => _idle?.cancel(),
              onPointerUp: (_) => _schedule(),
              onPointerCancel: (_) => _schedule(),
              child: Stack(
                children: [
                  // WebView 包裹 Padding（边距由 Flutter 实现，CSS margin=0）
                  Padding(
                    padding: _padding,
                    child: InAppWebView(
                      initialUrlRequest: isDesktop ? null : URLRequest(url: _url),
                      initialSettings: _WebSettings(View.of(context).viewId),
                      onWebViewCreated: (controller) {
                        this.controller = controller;
                        if (ReaderWindow.contains(context)) {
                          ReaderWindow.focused.addListener(_syncTextureRate);
                          _syncTextureRate();
                        }
                        controller.addJavaScriptHandler(
                          handlerName: 'load',
                          callback: (_) {
                            if (!mounted) return;
                            if (isDesktop) Focus.of(context).requestFocus();
                            _showPage();
                          },
                        );
                        controller.addJavaScriptHandler(
                          handlerName: 'resize',
                          callback: (_) {
                            if (mounted) _showPage();
                          },
                        );
                        controller.addJavaScriptHandler(
                          handlerName: 'mediaPlaying',
                          callback: (args) {
                            if (!mounted) return;
                            _playing = args.first as bool;
                            _clearCache();
                          },
                        );
                        _selection.bind(context, controller, _cubit, () => _padding, jumpToLink);
                        if (isDesktop) {
                          controller.addJavaScriptHandler(
                            handlerName: 'onKeyDown',
                            callback: (args) {
                              if (mounted && ModalRoute.isCurrentOf(context) == true && args.first is String) {
                                widget.onKey(args.first);
                              }
                            },
                          );
                          controller.addJavaScriptHandler(
                            handlerName: 'onMouseClick',
                            callback: (args) {
                              if (!mounted || _selection.dismissHighlight()) return;
                              final payload = args.first;
                              if (payload is String) {
                                _openLink(payload);
                              } else {
                                widget.onShowOverlay();
                              }
                            },
                          );
                          controller.loadUrl(urlRequest: URLRequest(url: _url));
                        }
                      },
                      onReceivedError: (controller, request, error) {
                        if (request.isForMainFrame == true) setState(() => _stage = _Stage.shellError);
                      },
                      onReceivedHttpError: (controller, request, response) {
                        if (request.isForMainFrame == true) setState(() => _stage = _Stage.shellError);
                      },
                    ),
                  ),
                  if (preview?.saved ?? (widget.hasBookmark && _stage == _Stage.ready))
                    BookmarkRibbon.onPage(_padding.top, inset: _ribbonInset, animate: preview == null),
                ],
              ),
            ),
          ),
        ),
        if (_cover != null)
          Positioned.fill(child: AbsorbPointer(child: RawImage(image: _cover, fit: BoxFit.fill))),
        if (_stage == _Stage.shellError || _stage == _Stage.chapterError)
          ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: CommonErrorView(onTap: _retry),
          )
        else if (_stage == _Stage.shell || _stage == _Stage.loading)
          const PageLoadingView(),
      ],
    );
  }

  bool get _texture => Platform.isAndroid || Platform.isWindows;
  double get _ribbonInset => widget.layout == null ? BookmarkRibbon.pageInset : BookLayout.ribbonInset;

  Future<ui.Image> _capturePage({bool native = false}) async {
    final boundary = _pageKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final ratio = _appearance!.$3;
    if (_texture && !native) return boundary.toImageSync(pixelRatio: ratio);

    // WKWebView 和 Windows 纹理超时的原生截图都按实际视口合成。
    final bytes = await controller.takeScreenshot();
    if (bytes == null || !mounted) throw StateError('网页截图失败');
    final page = await decodeImageFromList(bytes);
    try {
      if (!mounted) throw StateError('阅读页已关闭');
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.scale(ratio);
      canvas.drawImageRect(
        page,
        Rect.fromLTWH(0, 0, page.width.toDouble(), page.height.toDouble()),
        _padding.deflateRect(Offset.zero & boundary.size),
        Paint(),
      );
      if (_preview?.saved ?? widget.hasBookmark) {
        final size = BookmarkRibbon.pageSize(_padding.top);
        canvas.translate(boundary.size.width - size.width - _ribbonInset, 0);
        RibbonPainter(Theme.of(context).colorScheme).paint(canvas, size);
      }
      final picture = recorder.endRecording();
      final image = picture.toImageSync((boundary.size.width * ratio).ceil(), (boundary.size.height * ratio).ceil());
      picture.dispose();
      return image;
    } finally {
      page.dispose();
    }
  }
}

// WebView2 在创建时需要知道所属的 Flutter 视图；插件的 windowId 专用于网页弹窗。
class _WebSettings extends InAppWebViewSettings {
  final int viewId;
  _WebSettings(this.viewId)
    : super(
        // Android 纹理合成让网页可由 RepaintBoundary 直接截取。
        useHybridComposition: false,
        javaScriptEnabled: true,
        domStorageEnabled: true,
        allowsInlineMediaPlayback: true,
        mediaPlaybackRequiresUserGesture: true,
        useOnDownloadStart: false,
        transparentBackground: true,
        disableContextMenu: true,
      );

  @override
  Map<String, dynamic> toMap({EnumMethod? enumMethod}) {
    final result = super.toMap(enumMethod: enumMethod);
    if (Platform.isWindows) result['flutterViewId'] = viewId;
    return result;
  }
}
