part of 'chapter_format_view.dart';

class _PageBody extends StatelessWidget {
  final EpubChapterFormatVo vo;
  final ChapterLayout layout;
  const _PageBody(this.vo, this.layout);

  Widget _ornament(Size size, String kind) {
    final still = BookOrnament(size, kind: kind);
    return Builder(builder: (context) {
      if (BookTheme.of(context) != BookTheme.lantern || MediaQuery.disableAnimationsOf(context)) return still;
      // 相邻页也会排版和截图，只在成为当前页之后播放一次。
      final active = context.select((EpubReaderFormatCubit reader) => reader.curIndex == vo.index);
      if (!active) return still;
      final dark = Theme.brightnessOf(context) == Brightness.dark;
      return ValueListenableBuilder(
        valueListenable: paperSettings(dark),
        builder: (_, _, _) {
          final prefs = GlobalConstant.instance;
          final paper = prefs.epubPaper(dark);
          if (!prefs.paperMotion || paper.mode != EpubBackground.builtIn || paper.opacity == 0) return still;
          return _LanternOrnament(key: ValueKey(vo.index), ornament: still);
        },
      );
    });
  }

  Widget _tagRow(HtmlContent content, ColorScheme colors) {
    final chips = <Widget>[];
    for (final run in content.runs) {
      if (chips.isNotEmpty) {
        chips.add(
          SizedBox(
            width: layout.tagGap,
            child: Text(
              ' · ',
              style: layout.caption.copyWith(color: colors.secondary),
              textAlign: TextAlign.center,
              textScaler: layout.scaler,
            ),
          ),
        );
      }
      final label = HtmlContent(
        tag: HtmlContentType.tags,
        content: content.content.substring(run.start - content.offset, run.end - content.offset),
        offset: run.start,
      );
      chips.add(
        Container(
          constraints: BoxConstraints(maxWidth: layout.width),
          padding: layout.tagPadding,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: .10),
            border: Border.all(
              color: colors.primary.withValues(alpha: .30),
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
            borderRadius: BorderRadius.circular(30),
          ),
          child: _richText(label, colors),
        ),
      );
    }
    return SizedBox(
      height: content.size.height,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: chips),
    );
  }

  Widget _table(List<HtmlContent> cells, ColorScheme colors) {
    final rows = <Widget>[];
    final line = BorderSide(color: colors.primary.withValues(alpha: .18), width: .7);
    for (var first = 0; first < cells.length;) {
      final row = cells[first].row!;
      final padding = layout.cellPadding(row.columns);
      final columns = <Widget>[];
      for (var j = 0; j < row.columns; j++) {
        final cell = cells[first + j];
        columns.add(
          Container(
            width: cell.size.width,
            height: cell.size.height,
            padding: padding,
            foregroundDecoration: j == 0 ? null : BoxDecoration(border: Border(left: line)),
            child: _richText(cell, colors),
          ),
        );
      }
      final tint = switch ((row.header, row.footer)) {
        (true, _) => .16,
        (_, true) => .11,
        _ => row.index.isEven ? .055 : .0,
      };
      rows.add(
        Container(
          color: colors.primary.withValues(alpha: tint),
          foregroundDecoration: rows.isEmpty ? null : BoxDecoration(border: Border(top: line)),
          child: Row(children: columns),
        ),
      );
      first += row.columns;
    }
    const radius = BorderRadius.all(Radius.circular(12));
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surface.withValues(alpha: .48), borderRadius: radius),
      foregroundDecoration: BoxDecoration(border: Border.fromBorderSide(line), borderRadius: radius),
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }

  Widget _richText(HtmlContent content, ColorScheme colors, {bool center = false}) {
    final ink = colors.onSurface;
    final span = layout.spanFor(
      content,
      highlights: vo.highlights,
      match: vo.match,
      color: switch (content.tag) {
        HtmlContentType.tags ||
        HtmlContentType.tableCaption ||
        HtmlContentType.headerCell ||
        HtmlContentType.term ||
        HtmlContentType.summary => colors.primary,
        HtmlContentType.h6 || HtmlContentType.note || HtmlContentType.aside => colors.onSurfaceVariant,
        final tag when tag.isHeading => colors.primary,
        HtmlContentType.caption => ink.withValues(alpha: .75),
        HtmlContentType.quote => ink.withValues(alpha: .86),
        _ => ink,
      },
      accent: colors.primary,
      secondary: colors.secondary,
    );
    return Text.rich(
      span,
      strutStyle: StrutStyle.fromTextStyle(span.style!, forceStrutHeight: true),
      textScaler: layout.scaler,
      textDirection: layout.direction,
      locale: layout.locale,
      textAlign: center ? TextAlign.center : TextAlign.start,
    );
  }

  void _addImage(List<Widget> children, HtmlContent content, ColorScheme colors) {
    final radius = content.tag == HtmlContentType.portrait ? BorderRadius.circular(12) : null;
    children.add(
      Center(
        child: Container(
          width: content.size.width,
          height: content.size.height,
          clipBehavior: radius == null ? Clip.none : Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: radius),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: colors.onSurface.withValues(alpha: .12)),
          ),
          child: MetaData(
            metaData: content,
            behavior: HitTestBehavior.opaque,
            child: Image.memory(content.imageBytes!, fit: BoxFit.contain),
          ),
        ),
      ),
    );
    if (content.imageTitle case final title?) {
      children.add(
        SelectionContainer.disabled(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: layout.captionSpace),
              child: Padding(
                padding: EdgeInsets.only(top: layout.captionGap),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: layout.caption.copyWith(color: colors.onSurface.withValues(alpha: .75)),
                  strutStyle: StrutStyle.fromTextStyle(layout.caption, forceStrutHeight: true),
                  textScaler: layout.scaler,
                  locale: layout.locale,
                  textDirection: layout.direction,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      );
    }
  }

  Widget _rule(double height, ColorScheme colors) {
    final line = Flexible(child: SizedBox(width: 48, child: Divider(color: colors.primary.withValues(alpha: .42))));
    return SizedBox(
      height: height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 10,
        children: [
          line,
          const BookOrnament(Size(70, 16), kind: 'divider'),
          line,
        ],
      ),
    );
  }

  Widget? _marker(HtmlContent content, ColorScheme colors) {
    if (content.tag == HtmlContentType.h3 || content.tag == HtmlContentType.h4) {
      if (content.isContinuation) return null;
      final unit = layout.characterWidth;
      return Align(
        alignment: Alignment.centerLeft,
        child: content.tag == HtmlContentType.h3
            ? Container(
                width: 3,
                height: unit,
                decoration: BoxDecoration(color: colors.primary, borderRadius: BorderRadius.circular(2)),
              )
            : Transform.rotate(angle: pi / 4, child: Container(width: unit * .4, height: unit * .4, color: colors.tertiary)),
      );
    }
    if (content.tag == HtmlContentType.quote || content.tag == HtmlContentType.aside) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          width: 3,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: .5),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      );
    }
    if (content.isContinuation || content.marker == null) return null;
    return SelectionContainer.disabled(
      child: Align(
        alignment: Alignment.topRight,
        child: SizedBox(
          width: layout.listMarkerWidth,
          child: Align(
            alignment: Alignment.topLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(content.marker!, style: layout.body.copyWith(color: colors.primary)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paragraph(HtmlContent content, ColorScheme colors) {
    final centered = content.tag == HtmlContentType.h2 || content.tag == HtmlContentType.term;
    final caption = content.tag == HtmlContentType.caption || content.tag == HtmlContentType.tableCaption;
    final inset = layout.inset(content);
    final text = _richText(
      content,
      colors,
      center: caption || centered,
    ).sizedBox(height: content.size.height);
    if (content.tag == HtmlContentType.afterword) return text;
    if (content.tag == HtmlContentType.pre) {
      return Container(
        width: layout.width,
        padding: EdgeInsets.symmetric(horizontal: inset / 2),
        decoration: BoxDecoration(color: colors.primary.withValues(alpha: .08), borderRadius: BorderRadius.circular(8)),
        child: text,
      );
    }
    if (centered) {
      if (layout.width - content.size.width < 80 || content.isContinuation) return Center(child: text);
      final ink = colors.primary.withValues(alpha: .42);
      final line = content.tag == HtmlContentType.term
          ? Divider(color: colors.primary.withValues(alpha: .3), height: 1)
          : Container(
              height: 1,
              decoration: BoxDecoration(gradient: LinearGradient(colors: [ink.withValues(alpha: 0), ink])),
            );
      return Row(
        spacing: 14,
        children: [Expanded(child: line), text, Expanded(child: RotatedBox(quarterTurns: 2, child: line))],
      );
    }

    if (inset > 0) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: inset, height: content.size.height, child: _marker(content, colors)),
          Expanded(child: text),
        ],
      );
    }
    if (content.tag == HtmlContentType.h1 && !content.isContinuation) {
      // 只利用原有标题行的空白，长标题保留整行宽度。
      return Row(
        children: [
          Expanded(child: text),
          if (layout.width - content.size.width >= 112)
            _ornament(Size(98, min(24.5, content.size.height)), 'chapter'),
        ],
      );
    }
    return caption ? Center(child: text) : text;
  }

  @override
  Widget build(BuildContext context) {
    final contents = vo.contents;
    final padding = layout.padding;
    if (contents.isEmpty && layout.bookLayout == null) {
      return const Center(child: Text('暂无内容'));
    }

    final colors = Theme.of(context).colorScheme;
    final left = <Widget>[];
    final right = <Widget>[];
    var children = left;
    for (var i = 0; i < contents.length; i++) {
      final content = contents[i];
      if (i == vo.rightStart) children = right;
      final afterword = content.tag == HtmlContentType.afterword;
      final previous = i > 0 && i != vo.rightStart ? contents[i - 1].tag : null;
      final continued = previous == content.tag;
      final chapterRule = previous == HtmlContentType.h1 && !continued && !content.tag.hasTopRule && content.tag != HtmlContentType.rule;
      final rule = content.tag.hasTopRule && !continued && !content.isContinuation;
      // 分隔线只占用分页器预留的段距，跨栏续排时不重复绘制。
      if ((rule || chapterRule) && content.paddingTop >= 1) {
        children.add(Container(
          width: layout.width * (chapterRule || afterword ? 1 : .36),
          height: 1,
          margin: EdgeInsets.symmetric(vertical: (content.paddingTop - 1) / 2),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [colors.primary.withValues(alpha: chapterRule ? .32 : .48), colors.primary.withAlpha(0)]),
          ),
        ));
      } else {
        children.add(SizedBox(height: content.paddingTop));
      }
      if (content.row case final row?) {
        var end = i + row.columns;
        while (end < contents.length && end != vo.rightStart && (contents[end].row?.index ?? 0) > 0) {
          end += row.columns;
        }
        children.add(_table(contents.sublist(i, end), colors));
        i = end - 1;
      } else if (content.tag == HtmlContentType.tags) {
        children.add(_tagRow(content, colors));
      } else if (content.media case final clip?) {
        children.add(
          SizedBox.fromSize(
            size: content.size,
            child: MetaData(
              metaData: clip,
              child: SelectionContainer.disabled(
                child: Builder(
                  builder: (context) {
                    // 双栏预排会保留邻页，只在当前页保留可播放的实例。
                    final active = context.select((EpubReaderFormatCubit reader) => reader.curIndex == vo.index);
                    return EpubMedia(clip, context.read<EpubReaderFormatCubit>().extractor, key: ValueKey((clip, active)));
                  },
                ),
              ),
            ),
          ),
        );
      } else if (content.isImage) {
        _addImage(children, content, colors);
      } else if (content.tag == HtmlContentType.rule) {
        children.add(_rule(content.size.height, colors));
      } else if (afterword) {
        final paragraphs = [_paragraph(content, colors)];
        while (i + 1 < contents.length && i + 1 != vo.rightStart && contents[i + 1].tag == content.tag) {
          final next = contents[++i];
          paragraphs.add(SizedBox(height: next.paddingTop));
          paragraphs.add(_paragraph(next, colors));
        }
        children.add(Container(
          width: layout.width,
          padding: EdgeInsets.symmetric(horizontal: layout.characterWidth, vertical: layout.afterwordPadding),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              colors.primary.withValues(alpha: colors.brightness == Brightness.dark ? .16 : .14),
              colors.primary.withValues(alpha: .035),
            ]),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: paragraphs),
        ));
      } else if (content.tag == HtmlContentType.aside) {
        children.add(ColoredBox(color: colors.primary.withValues(alpha: .05), child: _paragraph(content, colors)));
      } else {
        children.add(_paragraph(content, colors));
      }
    }

    if (contents.isEmpty) {
      children.add(const Center(child: SelectionContainer.disabled(child: Text('暂无内容'))));
    } else if (vo.index.page == vo.index.totalPage - 1) {
      children.add(
        Flexible(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: 80,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _ornament(const Size(212, 48), 'end'),
              ),
            ),
          ),
        ),
      );
    }

    Widget column(List<Widget> items) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: items);
    return Stack(
      children: [
        // 页边空白也参加长按竞争，避免 SelectionArea 吸附到最近一段的末字。
        if (!isDesktop) GestureDetector(behavior: HitTestBehavior.opaque, onLongPress: () {}, child: const SizedBox.expand()),
        // 缩放时在新分页完成之前沿用上一帧的排版尺寸。
        Positioned(
          left: padding.left + layout.sideInset,
          // 两栏各自平分整字排版的余量，中缝两侧也各留一份。
          width: layout.spread ? layout.screen.width - padding.horizontal - 2 * layout.sideInset : layout.width,
          top: padding.top,
          height: layout.height,
          child: layout.spread
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final items in [left, right])
                      SizedBox(
                        width: layout.width,
                        child: _SelectionColumn(child: column(items)),
                      ),
                  ],
                )
              : column(left),
        ),
        if (vo.saved)
          BookmarkRibbon.onPage(padding.top, inset: layout.bookLayout == null ? BookmarkRibbon.pageInset : BookLayout.ribbonInset),
      ],
    );
  }
}

class _LanternOrnament extends StatelessWidget {
  final BookOrnament ornament;
  const _LanternOrnament({super.key, required this.ornament});

  @override
  Widget build(BuildContext context) {
    final end = ornament.kind == 'end';
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1450),
        child: end ? BookOrnament(ornament.size, kind: 'end-body') : ornament,
        builder: (_, t, child) {
          if (!end) return CustomPaint(foregroundPainter: _LampLight(t), child: child);
          // 以原画尾根 (159, 58) 为轴，尾尖先扬起再轻轻落回。
          final u = ((t - .12) / .88).clamp(0.0, 1.0);
          return Stack(
            children: [
              child!,
              Positioned.fill(
                child: Transform.rotate(
                  alignment: const Alignment(0, 22 / 36),
                  angle: -.21 * sin(2 * pi * u) * sin(pi * u) * (1 - .62 * u),
                  child: const VectorGraphic(
                    loader: AssetBytesLoader('assets/ornaments/lantern-tail.vec'),
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LampLight extends CustomPainter {
  final double t;
  const _LampLight(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final u = ((t - .12) / .88).clamp(0.0, 1.0);
    if (u == 0 || u == 1) return;
    canvas.translate(size.width / 2, size.height / 2);
    final scale = min(size.width / 160, size.height / 40);
    canvas.scale(scale);
    final gold = const Color(0xffffb332).withValues(alpha: .76 * sin(pi * sqrt(u)));
    final area = Rect.fromCircle(center: const Offset(0, -3), radius: 17);
    canvas.drawCircle(area.center, 17, Paint()..shader = RadialGradient(colors: [gold, gold.withAlpha(0)]).createShader(area));
    final light = Paint()..color = gold;
    for (final side in [-1, 1]) {
      canvas.drawCircle(Offset(side * (12 + 61 * u), -10 + 13 * u), 2.6, light);
    }
  }

  @override
  bool shouldRepaint(_LampLight old) => old.t != t;
}
