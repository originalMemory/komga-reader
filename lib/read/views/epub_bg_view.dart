import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable, kDebugMode;
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/ui/landscape.dart' show paintFlowerCorner;
import 'package:komga_reader/common/ui/reader_window.dart';

part 'epub_frame_painter.dart';
part 'reader_footer_art.dart';
part 'paper_motion.dart';
part 'paper_motion_painter.dart';

// 单栏从原画裁切时，动效和插画使用同一片区域。
Alignment _paperAlignment(BookTheme theme, bool? spread) => switch (spread) {
  null => Alignment.center,
  _ when theme == BookTheme.lantern => const Alignment(1, .36),
  false when theme == BookTheme.seasons => Alignment.centerLeft,
  false when theme == BookTheme.jade => const Alignment(1, -.62),
  _ => const Alignment(0, -.62),
};

ValueListenable<Box> paperSettings(bool dark, {bool manga = false}) {
  final key = GlobalConstant.instance.paperKey(dark);
  return GlobalConstant.instance.commonBox.listenable(keys: [
    key,
    GlobalConstant.paperMotionKey,
    if (!manga) ...[
      GlobalConstant.frameThemeKey,
      GlobalConstant.sharePaperEnabledKey,
      '${key}ImageOpacity',
      for (final source in [key, GlobalConstant.sharedPaperKey]) ...[
        '${source}Theme',
        '${source}Mode',
        '${source}Color',
        '${source}Image',
        '${source}Contain',
      ],
    ],
  ]);
}

/// @author wuhb
/// @createdOn 2025/11/21
/// 阅读背景视图
class EpubBgView extends StatelessWidget {
  final bool? spread;
  final bool manga;
  final int pageTurns;
  const EpubBgView({super.key, this.spread, this.manga = false, this.pageTurns = 0});

  static Color paperColor(bool dark, EpubPaper paper) {
    if (paper.mode != EpubBackground.solid) return paper.theme.paper(dark);
    final color = Color(0xff000000 | paper.color);
    if (!dark || !paper.shared) return color;
    // 保留日间色相，限制夜间纸面的亮度和饱和度，避免亮底吞掉浅色正文。
    final hsl = HSLColor.fromColor(color);
    return hsl.withSaturation((hsl.saturation * .55).clamp(0, .32)).withLightness(.09 + hsl.lightness * .06).toColor();
  }

  static File imageFile(int id) => File('${appDataDirectory.path}/paper-$id');

  static ImageProvider customImage(int id) =>
      ResizeImage(FileImage(imageFile(id)), width: 2560, height: 2560, policy: ResizeImagePolicy.fit);

  DecorationImage? _illustration(bool dark, EpubPaper paper) {
    if (paper.mode == EpubBackground.solid) return null;
    if (paper.mode == EpubBackground.image) {
      return DecorationImage(
        image: customImage(paper.image!),
        fit: paper.contain ? BoxFit.contain : BoxFit.cover,
        opacity: paper.opacity,
        onError: (error, _) {
          if (kDebugMode) debugPrint('读取自定义阅读背景失败: $error');
        },
      );
    }
    if (paper.theme == BookTheme.plain) return null;
    return DecorationImage(
      image: AssetImage(paper.theme.background(dark, phone: spread == null)),
      fit: BoxFit.cover,
      alignment: _paperAlignment(paper.theme, spread),
      opacity: paper.opacity * (dark ? .72 : 1) * (manga ? .65 : 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final prefs = GlobalConstant.instance;
    return ValueListenableBuilder(
      valueListenable: paperSettings(dark, manga: manga),
      builder: (_, _, _) {
        final paper = prefs.epubPaper(dark, manga: manga);
        final frame = spread == null ? null : _EpubFramePainter(prefs.activeFrame, dark, spread!);
        final contain = paper.mode == EpubBackground.image && paper.contain;
        final illustration = _illustration(dark, paper);
        final page = ColoredBox(
          color: paperColor(dark, paper),
          child: Padding(
            padding: contain && frame != null ? _EpubFramePainter.imageInsets : EdgeInsets.zero,
            child: DecoratedBox(
              decoration: BoxDecoration(image: illustration),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: illustration != null && paper.mode == EpubBackground.builtIn
                      ? RadialGradient(
                          radius: .8,
                          colors: [
                            paper.theme.paper(dark).withValues(alpha: .33),
                            paper.theme.paper(dark).withValues(alpha: 0),
                          ],
                        )
                      : null,
                ),
                child: frame == null ? SizedBox.fromSize(size: MediaQuery.sizeOf(context)) : const SizedBox.expand(),
              ),
            ),
          ),
        );
        final animate = prefs.paperMotion && !MediaQuery.disableAnimationsOf(context) &&
            paper.mode == EpubBackground.builtIn && illustration != null && paper.opacity > 0;
        final background = animate ? _PaperMotion(
          pageTurns: pageTurns,
          style: (theme: paper.theme, dark: dark, manga: false, opacity: (paper.opacity / (dark ? .40 : .32)).clamp(0.0, 1.0)),
          illustration: illustration,
          spread: spread,
          child: page,
        ) : page;
        if (frame == null) return background;
        return RepaintBoundary(
          child: CustomPaint(foregroundPainter: frame, child: background),
        );
      },
    );
  }
}

class MangaPaper extends StatelessWidget {
  final bool spread;
  final double captionHeight;
  const MangaPaper({super.key, required this.spread, this.captionHeight = 0});

  @override
  Widget build(BuildContext context) {
    if (!isLargeScreen(MediaQuery.sizeOf(context))) {
      return const EpubBgView(manga: true);
    }
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final theme = BookTheme.of(context);
    if (theme == BookTheme.plain) {
      return ColoredBox(
        color: theme.paper(dark),
        child: spread ? VerticalDivider(width: 1, indent: captionHeight) : null,
      );
    }
    final prefs = GlobalConstant.instance;
    final illustration = DecorationImage(
      image: AssetImage(theme.mangaBackground(dark)),
      fit: BoxFit.cover,
      alignment: const Alignment(1, -.45),
    );
    return ValueListenableBuilder(
      valueListenable: prefs.commonBox.listenable(keys: [GlobalConstant.paperMotionKey]),
      child: DecoratedBox(decoration: BoxDecoration(color: theme.paper(dark), image: illustration)),
      builder: (context, _, paper) => CustomPaint(
        foregroundPainter: _BookEdges(dark, spread, theme, captionHeight),
        child: prefs.paperMotion && !MediaQuery.disableAnimationsOf(context)
            ? _PaperMotion(
                style: (theme: theme, dark: dark, manga: true, opacity: 1.0),
                illustration: illustration,
                spread: spread,
                child: paper!,
              )
            : paper,
      ),
    );
  }
}

class _BookEdges extends CustomPainter {
  final bool dark;
  final bool spread;
  final BookTheme theme;
  final double captionHeight;
  const _BookEdges(this.dark, this.spread, this.theme, this.captionHeight);

  @override
  void paint(Canvas canvas, Size size) {
    final paper = theme.paper(dark);
    final shade = theme.shade(dark);
    final paint = Paint();
    final rect = Offset.zero & size;
    if (size.shortestSide < 24) return;
    final sheet = Rect.fromLTRB(7, 4, size.width - 7, size.height - 5);
    final inner = RRect.fromRectAndRadius(sheet, const Radius.circular(4));
    final edge = theme == BookTheme.seasons ? Color(dark ? 0xff142c33 : 0xff325454) : Color.lerp(shade, paper, .1)!;
    canvas.drawDRRect(RRect.fromRectAndRadius(rect, Radius.zero), inner.inflate(3.75), paint..color = edge);
    for (var i = 3; i > 0; i--) {
      canvas.drawDRRect(inner.inflate(i * 1.25), inner.inflate((i - 1) * 1.25),
          paint..color = i.isOdd ? Color.lerp(paper, shade, .4)! : paper);
    }
    canvas.save();
    canvas.clipRRect(inner);
    // 窗口栏和正文共用纸面与书缘，蒙层只画在纸面以内。
    if (captionHeight > 0) {
      final bar = Rect.fromLTRB(sheet.left, sheet.top, sheet.right, captionHeight);
      final ink = theme.ink(dark);
      final tint = ink.withAlpha(28);
      paint.shader = LinearGradient(colors: [tint, paper.withAlpha(100), tint]).createShader(bar);
      canvas.drawRect(bar, paint);
      canvas.drawLine(
        bar.bottomLeft,
        bar.bottomRight,
        Paint()
          ..color = ink.withAlpha(35)
          ..strokeWidth = .6,
      );
    }
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [shade.withValues(alpha: .075), Colors.transparent, Colors.transparent, paper.withValues(alpha: .82)],
      stops: const [0, .05, .88, 1],
    ).createShader(sheet);
    canvas.drawRect(sheet, paint);
    for (final right in [false, true]) {
      canvas.save();
      if (right) {
        canvas.translate(size.width, 0);
        canvas.scale(-1, 1);
      }
      paint.shader = LinearGradient(colors: [shade.withValues(alpha: .17), Colors.transparent])
          .createShader(const Rect.fromLTWH(7, 0, 24, 1));
      canvas.drawRect(sheet, paint);
      canvas.restore();
    }
    if (spread) {
      final fold = Rect.fromCenter(center: rect.center, width: 56, height: size.height);
      paint.shader = LinearGradient(
        colors: [
          Colors.transparent,
          shade.withValues(alpha: .12),
          shade.withValues(alpha: .2),
          shade.withValues(alpha: .32),
          Colors.white.withValues(alpha: .11),
          shade.withValues(alpha: .13),
          Colors.transparent,
        ],
        stops: const [0, .34, .49, .5, .51, .62, 1],
      ).createShader(fold);
      if (captionHeight == 0) {
        canvas.drawRect(fold, paint);
      } else {
        // 只在中缝顶部的窄条内渐隐，避开居中的书名。
        final fade = Rect.fromLTRB(fold.left, captionHeight - 10, fold.right, captionHeight + 20);
        canvas.saveLayer(fade, Paint());
        canvas.drawRect(fade, paint);
        canvas.drawRect(
          fade,
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = ui.Gradient.linear(fade.topCenter, fade.bottomCenter, [Colors.transparent, Colors.white]),
        );
        canvas.restore();
        canvas.drawRect(Rect.fromLTRB(fold.left, fade.bottom, fold.right, fold.bottom), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BookEdges old) =>
      old.dark != dark || old.spread != spread || old.theme != theme || old.captionHeight != captionHeight;
}

class ReaderStatusBar extends StatelessWidget {
  final String title;
  final String page;
  final Widget? progress;
  final double? sideWidth;
  final bool spread;
  final ({VoidCallback back, VoidCallback dismiss})? returnActions;
  final VoidCallback? onJumpToBody;
  final VoidCallback? onOpenContents;

  const ReaderStatusBar.chapter({
    super.key,
    required this.spread,
    this.returnActions,
    this.onJumpToBody,
    required this.title,
    required this.page,
    required this.progress,
    required this.onOpenContents,
  }) : sideWidth = null;
  const ReaderStatusBar.manga({
    super.key,
    required this.title,
    required this.page,
    required this.sideWidth,
    required this.onOpenContents,
  }) : progress = null,
      spread = false,
      returnActions = null,
      onJumpToBody = null;

  static Widget galleryLabel(BuildContext context, Widget child) =>
      _FooterArt.of(context, overlay: true).frame(child);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final art = _FooterArt.of(context);
    final width = MediaQuery.sizeOf(context).width;
    Widget ornament(Widget child) => art.frame(child, width: sideWidth != null ? 16 : width > 750 ? 36 : 24);
    final compact = width < 600;
    final ink = colors.onSurface;
    final label = Text(title, maxLines: 1, overflow: TextOverflow.ellipsis);
    final number = Text(page, style: const TextStyle(fontWeight: FontWeight.w600));
    if (sideWidth case final space?) {
      // 图片留白只限制可用宽度，书名和页码始终靠外沿对齐。
      Widget navigation(Widget child) => Tooltip(
        message: '打开导航',
        child: InkWell(
          onTap: onOpenContents,
          borderRadius: BorderRadius.circular(6),
          child: Center(widthFactor: 1, child: ornament(child)),
        ),
      );
      Widget slot(Widget child) => Flexible(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: space > 0 ? space : double.infinity),
          child: child,
        ),
      );
      return DefaultTextStyle(
        style: TextStyle(fontSize: compact ? 12 : 14, fontWeight: FontWeight.w500, color: ink),
        maxLines: 1,
        child: compact && !isDesktop
            ? Center(child: navigation(number))
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  slot(isDesktop ? navigation(label) : IgnorePointer(child: ornament(label))),
                  slot(navigation(number)),
                ],
              ),
      );
    }
    final pageInfo = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        number,
        Padding(padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 9), child: art.mark()),
        DefaultTextStyle.merge(style: TextStyle(color: art.ink), child: progress!),
      ],
    );
    final chapter = Tooltip(
      message: '打开目录 · $title',
      child: InkWell(
        onTap: onOpenContents,
        borderRadius: BorderRadius.circular(6),
        child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: label),
      ),
    );
    // 始终保留中间的操作空间，双栏放在书脊右侧。
    final controls = _linkControls(colors, art, compact);
    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle(
        style: TextStyle(
          fontSize: compact ? 12 : 15,
          fontWeight: compact ? FontWeight.w500 : FontWeight.w600,
          letterSpacing: compact ? .15 : .6,
          color: compact ? ink.withValues(alpha: .83) : ink,
        ),
        maxLines: 1,
        child: Row(
          children: [
            Expanded(
              child: compact
                  ? Row(
                      children: [
                        art.mark(),
                        const SizedBox(width: 5),
                        Flexible(child: chapter),
                      ],
                    )
                  : Align(alignment: Alignment.centerLeft, child: ornament(chapter)),
            ),
            if (!spread) controls,
            Expanded(
              child: Row(
                children: [
                  if (spread) ...[const SizedBox(width: 24), controls],
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: compact ? pageInfo : ornament(pageInfo),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _linkControls(ColorScheme colors, _FooterArt art, bool compact) {
    final actions = returnActions;
    final onTap = actions?.back ?? onJumpToBody;
    final label = actions == null ? '跳到正文' : '返回原处';
    return SizedBox(
      width: compact ? 76 : 126,
      child: onTap == null
          ? null
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Tooltip(
                    message: label,
                    child: InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 4,
                        children: [
                          if (actions != null) Icon(Icons.undo_rounded, color: art.ink, size: 18),
                          if (actions == null || !compact)
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(label, style: TextStyle(color: art.ink, fontSize: compact ? 12 : 13)),
                              ),
                            ),
                          if (actions == null)
                            Icon(Icons.keyboard_double_arrow_right_rounded, color: art.ink, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
                if (actions != null) ...[
                  Center(
                    child: Container(
                      width: 1,
                      height: 14,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [art.ink.withAlpha(0), art.ink.withValues(alpha: .72), art.ink.withAlpha(0)],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭返回入口',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 36),
                    onPressed: actions.dismiss,
                    icon: Icon(Icons.close_rounded, size: 16, color: colors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
    );
  }
}
