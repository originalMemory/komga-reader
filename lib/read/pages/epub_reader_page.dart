import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart' show SmartDialog;
import 'package:komga_reader/common/ui/title_bar.dart' show WindowCaption;
import 'package:komga_reader/common/router/app_router.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/cubits/epub_reader_format_cubit.dart';
import 'package:komga_reader/read/cubits/epub_reader_web_cubit.dart';
import 'package:komga_reader/read/utils/book_layout.dart';
import 'package:komga_reader/read/utils/chapter_layout.dart';
import 'package:komga_reader/read/views/chapter_format_view.dart';
import 'package:komga_reader/read/views/epub_link.dart';
import 'package:komga_reader/read/views/chapter_status_bar_view.dart';
import 'package:komga_reader/read/models/epub_chapter_format_vo.dart';
import 'package:komga_reader/read/models/epub_search.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart';
import 'package:komga_reader/read/pages/epub_left_drawer.dart';
import 'package:komga_reader/read/pages/epub_companion_view.dart';
import 'package:komga_reader/read/pages/epub_reader_ui_settings_drawer.dart';
import 'package:komga_reader/read/views/chapter_web_view.dart';
import 'package:komga_reader/read/views/reader_menu.dart';
import 'package:komga_reader/read/views/flip/reader_flip_gesture.dart';
import 'package:komga_reader/read/helper/reader_end.dart';

class EpubReaderPage<C extends EpubReaderBaseCubit> extends StatefulWidget {
  const EpubReaderPage({super.key});

  @override
  State<EpubReaderPage<C>> createState() => _EpubReaderPageState<C>();

  static Widget create(EpubReaderExtra extra) {
    // 桌面外部文件固定用原生网页，保留原书排版。
    final extract =
        !(isDesktop && extra.book == null) && GlobalConstant.instance.epubModeFor(extra.book?.id) == EpubDisplayMode.textExtraction;
    final reader = extract
        ? BlocProvider(create: (_) => EpubReaderFormatCubit(extra), child: const EpubReaderPage<EpubReaderFormatCubit>())
        : BlocProvider(create: (_) => EpubReaderWebCubit(extra), child: const EpubReaderPage<EpubReaderWebCubit>());
    return WindowCaption.wrap(reader, bookTitle: extra.progress.manifest.metadata.title);
  }
}

class _EpubReaderPageState<C extends EpubReaderBaseCubit> extends CommonPageState<EpubReaderPage<C>, C> {
  @override
  void listener(BuildContext context, BaseState state) {
    super.listener(context, state);
    if (state is InitialPositionMissing) {
      SmartDialog.showToast(cubit.extra.fromHistory ? '原书已变化，无法定位历史位置' : '未找到摘录原文，原文已变化');
      AppRouter.leaveReader(context);
    }
  }

  @override
  bool get useSafeArea => false;

  // 蒙层显示状态
  bool _showOverlay = false;
  bool _panelOpen = false;
  bool get _readerCovered => _showOverlay || _panelOpen;
  late final _end = cubit.temporary ? null : ReaderEnd(cubit.book!, cubit.incognito);

  /// 切换蒙层显示状态
  void _closeOverlay() => setState(() => _showOverlay = false);

  EpubReaderWebCubit get _web => cubit as EpubReaderWebCubit;

  final _readerFocus = FocusNode(debugLabel: 'EPUB 阅读页');

  Future<T> _showPanel<T>(Future<T> panel) async {
    setState(() => _panelOpen = true);
    final result = await panel;
    if (mounted) {
      setState(() => _panelOpen = false);
      if (isDesktop) _readerFocus.requestFocus();
    }
    return result;
  }

  Future<void> _showCompanion() async {
    final result = await _showPanel(showDialog<Object>(
      context: context,
      animationStyle: UiMotion.dialog(context),
      useSafeArea: false,
      builder: (_) => EpubCompanionView(reader: cubit),
    ));
    if (!mounted) return;
    switch (result) {
      case (int chapter, String anchor):
        _openChapter(chapter, anchor);
      case String name:
        _search(name);
    }
  }

  void _showLeftDrawer({int initialTabIndex = 0}) {
    _showPanel(
      EpubLeftDrawer.show(
        context,
        reader: cubit,
        initialTabIndex: initialTabIndex,
        onMatch: (hit) {
          if (_showOverlay) _closeOverlay();
          if (cubit case EpubReaderFormatCubit reader) {
            reader.jumpToSearch(hit);
          } else {
            _curPageKey.currentState?.jumpToSearch(hit);
          }
        },
        onBookmark: (mark) {
          if (cubit case EpubReaderFormatCubit reader) {
            reader.selectBookmark(mark);
          } else {
            _curPageKey.currentState?.selectBookmark(mark.position, mark.uuid);
          }
        },
        onChapterSelected: _openChapter,
      ),
    );
  }

  Future<Set<String>> _previousImages() async {
    if (cubit case EpubReaderFormatCubit reader) {
      final chapter = reader.currentChapter;
      final start = chapter.offsetAt(reader.curIndex.page);
      return {for (final entry in chapter.content.anchors.entries) if (entry.value < start) entry.key};
    }
    return _curPageKey.currentState!.previousImages();
  }

  Future<Map<String, dynamic>?> _screenStart() async {
    if (cubit case EpubReaderFormatCubit reader) {
      final chapter = reader.currentChapter;
      return chapter.bookmarkText.locator(chapter.offsetAt(reader.curIndex.page), '');
    }
    final mark = await _curPageKey.currentState?.screenBookmark(boundary: true);
    return mark?['locator'];
  }

  void _search([String? selection, Map<String, dynamic>? start]) {
    if (_panelOpen) return;
    if (selection != null) {
      cubit.search.reset(selection, SearchScope.before, cubit.curIndex, selectionStart: start);
    }
    _showLeftDrawer(initialTabIndex: cubit.temporary ? 1 : 2);
  }

  void _openChapter(int chapter, [String anchor = '', EpubMove move = EpubMove.jump]) {
    if (!mounted) return;
    if (cubit case EpubReaderFormatCubit reader) {
      reader.jumpToLink(chapter, anchor, (note) {
        if (mounted) showEpubNote(context, note);
      }, move: move);
    } else {
      _curPageKey.currentState?.jumpToLink(chapter, anchor, move: move);
    }
  }

  void _history(EpubMove move) {
    final history = cubit.history;
    final target = move == EpubMove.back ? history.back : history.forward;
    if (target == null) return;
    if (cubit case EpubReaderFormatCubit reader) {
      reader.restorePosition(target, move);
    } else {
      _curPageKey.currentState?.restorePosition(target, move);
    }
  }

  void _overflow() {
    cubit.confirmBookEnd();
    if (cubit.isAtEnd) _end?.show(context);
  }

  void _turn(bool forward) {
    final view = _curPageKey.currentState;
    if (_readerCovered || view?.interceptPageTurn == true) return;
    final flip = _flipKey?.currentState;
    if (flip != null) {
      forward ? flip.startNextPageAnim() : flip.startPrevPageAnim();
    } else if (forward && cubit.isAtEnd) {
      _overflow();
    } else if (cubit case EpubReaderFormatCubit reader) {
      reader.turnPage(forward: forward);
    } else {
      view?.turnPage(forward);
    }
  }

  static const _keys = {
    'ArrowLeft': LogicalKeyboardKey.arrowLeft,
    'ArrowRight': LogicalKeyboardKey.arrowRight,
    'PageUp': LogicalKeyboardKey.pageUp,
    'PageDown': LogicalKeyboardKey.pageDown,
    'Escape': LogicalKeyboardKey.escape,
  };

  void _key(String key) {
    if (_panelOpen) return;
    switch (key) {
      case 'HistoryBack':
        _history(EpubMove.back);
      case 'HistoryForward':
        _history(EpubMove.forward);
      case 'Find':
        _search();
      case 'ArrowLeft' || 'PageUp':
        _turn(false);
      case 'ArrowRight' || 'PageDown':
        _turn(true);
      case 'Escape':
        if (_showOverlay) {
          _closeOverlay();
        } else {
          AppRouter.leaveReader(context);
        }
    }
  }

  DateTime? _lastWheel;
  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    final now = DateTime.now();
    if (_lastWheel != null && now.difference(_lastWheel!) < const Duration(milliseconds: 350)) return;
    _lastWheel = now;
    _turn(event.scrollDelta.dy > 0);
  }

  GlobalKey<ReaderFlipGestureState>? _flipKey;
  final _curPageKey = GlobalKey<ChapterWebViewState>();
  final _paperKey = GlobalKey();
  late final StreamSubscription<NovelReadConfigChangedEvent> _configSub;

  @override
  void initState() {
    super.initState();
    cubit.previousImages = _previousImages;
    cubit.screenStart = _screenStart;
    cubit.searchSelection = _search;
    _configSub = EventUtil.listen<NovelReadConfigChangedEvent>(
      onData: (_) {
        setState(() {});
        _updateLayout();
      },
    );
  }

  void _updateLayout() {
    if (cubit case EpubReaderFormatCubit reader) reader.updateLayout(ChapterLayout(context));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateLayout();
  }

  @override
  Widget? buildBgView(BuildContext context, BaseState state) =>
      state is! EpubReaderFormatLoaded && !isLargeScreen(MediaQuery.sizeOf(context)) && cubit is EpubReaderFormatCubit
          ? const TickerMode(enabled: false, child: EpubBgView())
          : null;

  @override
  void dispose() {
    _readerFocus.dispose();
    _configSub.cancel();
    super.dispose();
  }

  @override
  Widget buildContent(BuildContext context, BaseState state) {
    final format = state is EpubReaderFormatLoaded ? state : null;
    final webStyle = GlobalConstant.instance.epubPageStyle(web: true);
    final webLayout = format == null ? BookLayout.forScreen(MediaQuery.sizeOf(context), webStyle) : null;
    final spread = format?.layout.spread ?? webLayout?.spread ?? false;
    void showOverlay() => setState(() => _showOverlay = true);
    final history = format?.history ?? (state as EpubReaderWebLoaded).history;
    final returnActions = history.quick ? (back: () => _history(EpubMove.back), dismiss: cubit.dismissReturn) : null;
    final body = cubit.body;
    final page = state is EpubReaderWebLoaded
        ? ChapterWebView(
            key: _curPageKey,
            vo: state.curVo,
            cubit: _web,
            overlay: _readerCovered,
            webStyle: webStyle,
            layout: webLayout,
            hasBookmark: state.hasBookmark == true,
            onKey: _key,
            onShowOverlay: showOverlay,
          )
        : null;
    void turn(bool forward) {
      if (cubit case EpubReaderFormatCubit reader) {
        reader.turnPage(forward: forward);
      } else {
        _curPageKey.currentState!.commitTurn();
      }
    }

    Widget textContent(EpubChapterFormatVo vo, bool current) {
      return ChapterFormatView(
        layout: format!.layout,
        vo: vo,
        current: current,
        onShowOverlay: isDesktop ? showOverlay : null,
      );
    }

    // 文字重排后替换动画状态，网页的快照由单个 WebView 自行管理。
    _flipKey = spread ? GlobalObjectKey<ReaderFlipGestureState>(format?.layout ?? _curPageKey) : null;
    final pageHeight = MediaQuery.sizeOf(context).height;
    Widget textPage(GlobalKey key, EpubChapterFormatVo vo, {bool current = false}) {
      return Positioned(
        key: ObjectKey(key),
        top: current ? 0 : pageHeight,
        left: 0,
        right: 0,
        height: pageHeight,
        child: RepaintBoundary(
          key: key,
          child: ExcludeFocus(
            excluding: !current,
            child: ExcludeSemantics(excluding: !current, child: textContent(vo, current)),
          ),
        ),
      );
    }

    final reader = isDesktop && !spread
        ? page ?? textContent(format!.curChapterFormatVo, true)
        : ReaderFlipGesture(
            trackTurn: cubit.trackTurn,
            key: _flipKey,
            paperKey: _paperKey,
            spread: spread,
            prepareTextSpread: spread && format != null ? (cubit as EpubReaderFormatCubit).prepareAdjacent : null,
            flipType: GlobalConstant.instance.flipType,
            showOverlay: showOverlay,
            isShowingOverlay: _readerCovered,
            textMode: format != null,
            intercept: page == null ? null : () => _curPageKey.currentState?.interceptPageTurn ?? true,
            hitsMedia: page == null ? null : (point) => _curPageKey.currentState?.hitsMedia(point),
            handleTap: page == null || isDesktop ? null : (point) => _curPageKey.currentState!.handleTap(point),
            canSwitchToNextPage: () => !cubit.isAtEnd,
            prepareTurn: page == null
                ? null
                : (forward, current, target, takeNext) =>
                      _curPageKey.currentState!.prepareTurn(forward, current, target, takeNext),
            cancelTurn: page == null ? null : () => _curPageKey.currentState!.cancelTurn(),
            switchToNextPage: () => turn(true),
            switchToPrevPage: () => turn(false),
            onNextPageOverflow: _overflow,
            buildBooks: (prevPageKey, curPageKey, nextPageKey) => [
              ?page,
              if (format != null) ...[
                if (format.prevChapterFormatVo case final prev?) textPage(prevPageKey, prev),
                if (format.nextChapterFormatVo case final next?) textPage(nextPageKey, next),
                textPage(curPageKey, format.curChapterFormatVo, current: true),
              ],
            ],
          );
    // 页脚不参与翻页手势和快照，桌面键盘快捷键仍覆盖页脚按钮。
    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              key: _paperKey,
              child: TickerMode(
                enabled: !_readerCovered,
                child: EpubBgView(spread: (format?.layout.bookLayout ?? webLayout)?.spread, pageTurns: cubit.pageTurns),
              ),
            ),
          ),
        ),
        reader,
        ChapterStatusBarView(
          layout: format?.layout.bookLayout ?? webLayout,
          onOpenContents: _showLeftDrawer,
          returnActions: returnActions,
          onJumpToBody: body != null && cubit.curIndex.chapter < body.chapter
              ? () => _openChapter(body.chapter, body.anchor)
              : null,
          vo: format != null
              ? ChapterStatusBarVo.fromFormatVo(format.curChapterFormatVo)
              : ChapterStatusBarVo.fromWebVo(page!.vo),
          bookTitle: cubit.manifest.metadata.title,
        ),
        if (_showOverlay) _menu(state),
      ],
    );
    if (!isDesktop) return content;
    return Listener(
      onPointerSignal: _wheel,
      child: CallbackShortcuts(
        bindings: {
          for (final key in _keys.entries) SingleActivator(key.value): () => _key(key.key),
          const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () => _key('HistoryBack'),
          const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () => _key('HistoryForward'),
          const SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true): () => _key('HistoryBack'),
          const SingleActivator(LogicalKeyboardKey.bracketRight, meta: true): () => _key('HistoryForward'),
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): _search,
          const SingleActivator(LogicalKeyboardKey.keyF, meta: true): _search,
        },
        child: Focus(focusNode: _readerFocus, child: content),
      ),
    );
  }

  Widget _menu(BaseState state) {
    void bookmarks() => _showLeftDrawer(initialTabIndex: 1);
    void addBookmark() {
      if (cubit case EpubReaderFormatCubit reader) {
        reader.quickBookmark();
      } else {
        _curPageKey.currentState?.quickBookmark();
      }
    }

    final saved = switch (state) {
      EpubReaderWebLoaded(:final hasBookmark) => hasBookmark,
      EpubReaderFormatLoaded(:final curChapterFormatVo) when curChapterFormatVo.contents.isNotEmpty =>
        curChapterFormatVo.saved,
      _ => null,
    };
    final index = cubit.extra.index;
    return ReaderMenu(
      onClose: _closeOverlay,
      bookTitle: cubit.manifest.metadata.title,
      index: cubit.curIndex.chapter,
      count: cubit.manifest.readingOrder.length,
      titleAt: cubit.manifest.chapterTitle,
      estimate: index == null || index.skipped.isNotEmpty || index.words.last == 0
          ? null
          : (
              speed: cubit.readingSpeed,
              remaining: (chapter) {
                final position = cubit.curIndex;
                final current = position.chapter == chapter && position.totalPage > 0;
                final length = index.words[chapter + 1] - index.words[chapter];
                final read = current ? length * position.page ~/ position.totalPage : 0;
                return index.words.last - index.words[chapter] - read;
              },
            ),
      onChanged: _openChapter,
      onStep: (chapter) => _openChapter(chapter, '', EpubMove.turn),
      onHistoryBack: cubit.history.back == null ? null : () => _history(EpubMove.back),
      onHistoryForward: cubit.history.forward == null ? null : () => _history(EpubMove.forward),
      bookmark: cubit.temporary ? null : switch (saved) {
        true => (Icons.bookmark_rounded, '查看书签', bookmarks),
        false => (Icons.bookmark_add_outlined, '添加书签', addBookmark),
        null => null,
      },
      tools: [
        (Icons.format_list_bulleted_rounded, '目录', _showLeftDrawer),
        if (!cubit.temporary) (Icons.bookmarks_outlined, '书签', bookmarks),
        (Icons.search_rounded, '搜索', _search),
        (Icons.collections_bookmark_outlined, '随书', _showCompanion),
        (
          Icons.settings_rounded,
          '设置',
          () => _showPanel(EpubReaderUiSettingsDrawer.show(context, end: _end, web: state is EpubReaderWebLoaded)),
        ),
      ],
    );
  }

  @override
  void onAppPaused() {
    super.onAppPaused();
    cubit.onAppPaused();
  }

  @override
  void onAppResumed() {
    super.onAppResumed();
    cubit.onAppResumed();
  }
}
