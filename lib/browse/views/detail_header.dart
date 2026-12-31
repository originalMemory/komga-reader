import 'package:komga_reader/common/router/detail_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/browse/views/komga_info_row.dart';
import 'package:komga_reader/browse/views/komga_thumb_view.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/common/ui/title_bar.dart';

class DetailHeader extends StatelessWidget {
  static const _coverCorners = BorderRadius.all(Radius.circular(10));

  final KomgaThumbVo cover;
  final String? heroTag;
  final BookMotion? motion;
  final KomgaThumbVo? loadingCover;
  final String title;
  final String summary;
  final List<Widget> info;
  final List<Widget> details;
  final List<Widget> Function(bool wide)? actions;

  const DetailHeader({
    super.key,
    required this.cover,
    required this.heroTag,
    this.motion,
    this.loadingCover,
    required this.title,
    required this.summary,
    required this.info,
    required this.details,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth >= 720;
        final width = wide ? (bounds.maxWidth * .23).clamp(180.0, 260.0) : (bounds.maxWidth * .33).clamp(0.0, 180.0);
        final top = wide ? 32.0 : 22.0;
        final below = [
          ...?actions?.call(wide),
          if (summary.isNotEmpty)
            Text(summary, style: platformTextStyle(fontSize: 15, height: 1.75, color: colors.onSurface)),
        ];
        final fields = [
          if (TitleBar.titleOverflows(context, title, bounds.maxWidth)) KomgaInfoRow.buildLabelRow('全名', title, colors),
          ...details,
        ];
        final entrance = DetailPage.entranceAnimation(context);
        Widget shift(Widget child, {double begin = .45}) {
          final content = motion?.slide(child) ?? child;
          if (entrance == null) return content;
          final progress = entrance.drive(CurveTween(curve: Interval(begin, begin + .34, curve: Curves.easeOutCubic)));
          return FadeTransition(
            opacity: progress,
            child: AnimatedBuilder(
              animation: progress,
              child: content,
              builder: (_, child) => Transform.translate(offset: Offset(0, 12 * (1 - progress.value)), child: child),
            ),
          );
        }

        Widget coverView() {
          final shade = BookTheme.of(context).shade(colors.brightness == Brightness.dark);
          final fade = entrance != null && heroTag != null ? entrance.drive(CurveTween(curve: const Interval(.81, 1))) : null;
          Widget image = KomgaThumbView(
            vo: cover,
            loadingCover: loadingCover,
            width: width,
            height: width * 1.414,
            borderRadius: _coverCorners,
            heroTag: heroTag,
          );
          // Hero 飞行时原位只剩模糊阴影，Impeller 无法给它单独叠加父层透明度。
          if (fade != null) image = FadeTransition(opacity: fade, child: image);
          Widget child = AnimatedBuilder(
            animation: fade ?? kAlwaysCompleteAnimation,
            child: image,
            builder: (_, child) => DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: _coverCorners,
                boxShadow: [
                  if (fade == null || fade.value > 0)
                    BoxShadow(
                      color: shade.withValues(alpha: .22 * (fade?.value ?? 1)),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                ],
              ),
              child: child,
            ),
          );
          if (motion == null) return child;
          final route = ModalRoute.of(context)?.animation;
          if (heroTag == null && !motion!.preview && route != null) {
            child = FadeTransition(opacity: route, child: child);
          }
          return motion!.cover(child);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomPaint(
              painter: motion?.preview == true ? null : coverDecoration(context, width, top),
              child: Padding(
                padding: EdgeInsets.fromLTRB(18, top, 18, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        coverView(),
                        SizedBox(width: wide ? 32 : 18),
                        Expanded(
                          child: shift(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: wide ? 10 : 6,
                              children: [...info, if (wide) ...below],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!wide) ...below.map((child) => shift(child, begin: .54)),
                  ],
                ),
              ),
            ),
            if (fields.isNotEmpty)
              shift(
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: GlassSurface(
                    ornament: Ornament.detail,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(children: fields),
                  ),
                ),
                begin: .63,
              ),
          ],
        );
      },
    );
  }
}

/// 每层用自身宽度计算水平位移。封面与阴影一起移动，书页装饰留在原位。
class BookMotion {
  final Animation<double> position;
  final int slot;
  const BookMotion(this.position, this.slot);
  bool get preview => slot != 0;

  Widget slide(Widget child, {bool title = false}) => AnimatedBuilder(
    animation: position,
    child: child,
    builder: (_, child) {
      final x = slot - position.value;
      // 标题按文字本身的宽度滑动，在标题栏统一裁切。正文分区各自裁切，静止时保留卡片阴影。
      final shifted = FractionalTranslation(
        translation: Offset(x, 0),
        child: Transform.translate(offset: Offset(x * 24, 0), child: child),
      );
      return title
          ? Opacity(opacity: (1 - x.abs()).clamp(0.0, 1.0), child: shifted)
          : ClipRect(clipBehavior: x == 0 ? Clip.none : Clip.hardEdge, child: shifted);
    },
  );

  // 状态位于资料行的最右侧，先淡出，避免左侧文字移出后只剩按钮。
  Widget status(Widget child) => AnimatedBuilder(
    animation: position,
    child: child,
    builder: (_, child) {
      final distance = (slot - position.value).abs();
      return Opacity(opacity: (1 - distance / .3).clamp(0.0, 1.0), child: child);
    },
  );

  Widget cover(Widget child) => AnimatedBuilder(
    animation: position,
    child: child,
    builder: (_, child) {
      final x = (slot - position.value).clamp(-1.0, 1.0);
      return FractionalTranslation(
        translation: Offset(x * .25, 0),
        child: Transform.scale(
          scale: 1 - x.abs() * .08,
          child: Opacity(opacity: 1 - x.abs(), child: child),
        ),
      );
    },
  );
}
