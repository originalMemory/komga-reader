part of 'chapter_format_view.dart';

// 两栏分别注册为一个选区，避免 Flutter 按屏幕纵坐标交错排列左右段落。
class _SelectionColumn extends StatefulWidget {
  final Widget child;
  const _SelectionColumn({required this.child});

  @override
  State<_SelectionColumn> createState() => _SelectionColumnState();
}

class _SelectionColumnState extends State<_SelectionColumn> {
  final _delegate = _ColumnSelectionDelegate();

  @override
  Widget build(BuildContext context) => SelectionContainer(delegate: _delegate, child: widget.child);

  @override
  void dispose() {
    _delegate.dispose();
    super.dispose();
  }
}

class _ColumnSelectionDelegate extends StaticSelectionContainerDelegate {
  @override
  SelectionResult handleSelectionEdgeUpdate(SelectionEdgeUpdateEvent event) {
    // Flutter 默认按纵向连续文本寻找端点。鼠标越过栏边时，把本栏选到头/尾，再交给相邻栏。
    final bounds = MatrixUtils.transformRect(getTransformTo(null), Offset.zero & containerSize);
    final x = event.globalPosition.dx;
    if (x >= bounds.left && x <= bounds.right) return super.handleSelectionEdgeUpdate(event);
    final before = x < bounds.left;
    final point = before ? bounds.topLeft - const Offset(1, 1) : bounds.bottomRight + const Offset(1, 1);
    super.handleSelectionEdgeUpdate(
      event.type == SelectionEventType.startEdgeUpdate
          ? SelectionEdgeUpdateEvent.forStart(globalPosition: point)
          : SelectionEdgeUpdateEvent.forEnd(globalPosition: point),
    );
    return before ? SelectionResult.previous : SelectionResult.next;
  }
}

class _PageSelection extends StatefulWidget {
  final EpubChapterFormatVo vo;
  final ChapterLayout layout;
  final bool active;
  final VoidCallback? onShowOverlay;
  const _PageSelection({
    required super.key,
    required this.vo,
    required this.layout,
    required this.active,
    this.onShowOverlay,
  });

  @override
  State<_PageSelection> createState() => _PageSelectionState();
}

class _PageSelectionState extends State<_PageSelection> {
  // 页码和排版由 key 区分，前后页换位时正文不重新构建。
  late _PageBody _body = _PageBody(widget.vo, widget.layout);
  final _selection = SelectionListenerNotifier();
  final _highlightMenu = ContextMenuController();
  final _area = GlobalKey<SelectionAreaState>();
  FocusNode? _desktopFocus;
  Offset? _down;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    if (widget.onShowOverlay == null) return;
    _desktopFocus = FocusNode(
      debugLabel: 'EPUB 正文',
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent ||
            event.logicalKey != LogicalKeyboardKey.escape ||
            (!_selecting && !_highlightMenu.isShown)) {
          return KeyEventResult.ignored;
        }
        _highlightMenu.remove();
        _area.currentState!.selectableRegion.clearSelection();
        return KeyEventResult.handled;
      },
    );
    if (widget.active) _focusPage();
  }

  void _focusPage() {
    if (!SmartDialog.checkExist(dialogTypes: {SmartAllDialogType.custom})) _desktopFocus?.requestFocus();
  }

  @override
  void didUpdateWidget(_PageSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.vo != oldWidget.vo) _body = _PageBody(widget.vo, widget.layout);
    if (widget.active == oldWidget.active) return;
    if (widget.active) {
      _focusPage();
    } else {
      _highlightMenu.remove();
      if (_selecting) _area.currentState!.selectableRegion.clearSelection();
    }
  }

  bool get _selecting => _selection.selection.status == SelectionStatus.uncollapsed;

  // 上下标通过阴影移位，Flutter 的原始命中框仍在基线上。
  BookLink? _scriptLink(RenderParagraph paragraph, Offset point) {
    final local = paragraph.globalToLocal(point);
    BookLink? link;
    BookLink? nearby;
    var closest = double.infinity;
    var start = 0;
    paragraph.text.visitChildren((span) {
      final end = start + (span as TextSpan).text!.length;
      if (span is LinkSpan && span.style?.shadows != null) {
        final position = local - span.style!.shadows!.first.offset;
        final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: end));
        for (final box in boxes) {
          final rect = box.toRect();
          if (rect.contains(position)) {
            link = span.link;
            break;
          }
          // 只放宽脚注的手势命中区域，不改字距、选区和原文偏移。
          if (span.link.note && const EdgeInsets.symmetric(horizontal: 4, vertical: 6).inflateRect(rect).contains(position)) {
            final distance = (position - rect.center).distanceSquared;
            if (distance < closest) {
              closest = distance;
              nearby = span.link;
            }
          }
        }
      }
      start = end;
      return link == null;
    });
    return link ?? nearby;
  }

  Future<void> _jump(int chapter, String anchor) =>
      context.read<EpubReaderFormatCubit>().jumpToLink(chapter, anchor, (note) {
        if (mounted) showEpubNote(context, note);
      });

  bool _tapContent(TapUpDetails tap) {
    if (_highlightMenu.isShown) {
      _highlightMenu.remove();
      return true;
    }

    if (!widget.vo.hasInteractiveContent && widget.vo.highlights.isEmpty) return false;
    // RenderParagraph 只将实际命中的字形对应的 TextSpan 加入命中路径，行末空白不算。
    final box = context.findRenderObject() as RenderBox;
    final hit = BoxHitTestResult();
    box.hitTest(hit, position: box.globalToLocal(tap.globalPosition));
    final targets = hit.path.map((entry) => entry.target);
    final metadata = targets.whereType<RenderMetaData>().firstOrNull?.metaData;
    if (metadata is EpubClip) return true;
    if (metadata is HtmlContent) {
      openChapterImage(context, context.read<EpubReaderFormatCubit>(), metadata, _jump);
      return true;
    }
    final span = targets.whereType<TextSpan>().firstOrNull;
    final paragraph = targets.whereType<RenderParagraph>().firstOrNull;
    final link = span is LinkSpan && span.style?.shadows == null
        ? span.link
        : paragraph != null && widget.vo.hasInteractiveContent
        ? _scriptLink(paragraph, tap.globalPosition)
        : null;
    if (link != null) {
      openEpubLink(context, context.read<EpubReaderFormatCubit>(), link, _jump);
      return true;
    }
    final id = span?.semanticsIdentifier;
    final highlight = widget.vo.highlights.where((item) => item.mark.uuid == id).firstOrNull;
    if (highlight == null) return false;
    final reader = context.read<EpubReaderFormatCubit>();
    final point = tap.globalPosition;
    showHighlightMenu(
      context: context,
      menu: _highlightMenu,
      reader: reader,
      jump: _jump,
      mark: highlight.mark,
      searchStart: reader.currentChapter.bookmarkText.locator(highlight.range.start, ''),
      copyText: reader.currentChapter.highlightCopyText(highlight.range),
      searchQuery: () => reader.currentChapter.searchQuery(highlight.range.start, highlight.range.end),
      anchors: TextSelectionToolbarAnchors(
        primaryAnchor: point.translate(0, -14),
        secondaryAnchor: point.translate(0, 14),
      ),
    );
    return true;
  }

  @override
  void dispose() {
    _highlightMenu.remove();
    _desktopFocus?.dispose();
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onShowOverlay case final show?) {
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          _dismissed = _selecting || _highlightMenu.isShown;
          _down = event.buttons == kPrimaryButton ? event.position : null;
          _highlightMenu.remove();
        },
        onPointerUp: (event) {
          final start = _down;
          if (start == null) return;
          if (_selecting) {
            _highlightMenu.show(
              context: context,
              contextMenuBuilder: (ctx) => _menu(ctx, _area.currentState!.selectableRegion),
            );
          } else if (!_dismissed &&
              (event.position - start).distance <= 5 &&
              !_tapContent(TapUpDetails(globalPosition: event.position, kind: event.kind))) {
            show();
          }
        },
        child: SelectionArea(
          key: _area,
          focusNode: _desktopFocus,
          contextMenuBuilder: _menu,
          child: SelectionListener(selectionNotifier: _selection, child: _body),
        ),
      );
    }
    final flip = context.findAncestorStateOfType<ReaderFlipGestureState>()!;
    return SelectionArea(
      key: _area,
      contextMenuBuilder: _menu,
      child: SelectionListener(
        selectionNotifier: _selection,
        child: ListenableBuilder(
          listenable: _selection,
          builder: (_, child) => flip.textGestures(
            child!,
            selecting: _selecting,
            consumeTap: _tapContent,
            onDragStart: _highlightMenu.remove,
          ),
          child: _body,
        ),
      ),
    );
  }

  Widget _menu(BuildContext _, SelectableRegionState region) {
    final range = _selection.selection.range;
    if (range == null) return const SizedBox.shrink();
    final reader = context.read<EpubReaderFormatCubit>();
    final selected = reader.currentChapter.selectedText(
      widget.vo.contents,
      widget.vo.highlights,
      range.startOffset,
      range.endOffset,
    );
    if (selected == null) return const SizedBox.shrink();
    void clear() {
      _highlightMenu.remove();
      region.hideToolbar();
      region.clearSelection();
    }

    return readerSelectionMenu(
      context: context,
      reader: reader,
      jump: _jump,
      content: selected.text,
      searchStart: reader.currentChapter.bookmarkText.locator(selected.offset, ''),
      copyText: selected.copyText,
      searchQuery: () =>
          reader.currentChapter.searchQuery(selected.offset, selected.offset + selected.text.trim().length),
      highlight: selected.highlight,
      clear: clear,
      anchors: region.contextMenuAnchors,
      selectAll: () => region.selectAll(SelectionChangedCause.toolbar),
      onHighlight: () {
        clear();
        reader.addTextBookmark(selected.text.trim(), selected.offset);
      },
    );
  }
}
