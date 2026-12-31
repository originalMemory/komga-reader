import 'dart:io';
import 'dart:math' as math;

import 'package:komga_reader/common/router/detail_page.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:extended_image/extended_image.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/dio_client.dart';
import 'package:komga_reader/common/global_constant.dart';

import 'package:equatable/equatable.dart';

class KomgaThumbVo extends Equatable {
  final String url;
  final String? bookId;
  final int showCount;
  final bool isUnread;

  const KomgaThumbVo({required this.url, this.bookId, this.showCount = 0, this.isUnread = false});

  @override
  List<Object?> get props => [url, bookId, showCount, isUnread];
}

/// 列表、阅读记录和详情共用封面转场，书名和角标留在原处。
class CoverHero extends Hero {
  final String coverId;
  final BorderRadius corners;
  final Widget image;

  CoverHero({super.key, required super.tag, required this.coverId, required this.corners, required this.image, Widget? child})
    : super(
        child: ClipRRect(borderRadius: corners, child: child ?? image),
        createRectTween: (begin, end) => MaterialRectCenterArcTween(begin: begin, end: end),
        flightShuttleBuilder: _flight,
      );

  static Widget _flight(
    BuildContext context,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext from,
    BuildContext to,
  ) {
    // pop 时路由动画从 1 回到 0，进入与返回共用同一组上下层封面。
    final push = direction == HeroFlightDirection.push;
    final theme = DetailPage.flightTheme(push ? to : from);
    final origin = ModalRoute.of(push ? from : to)?.settings;
    final destination = ModalRoute.of(push ? to : from)?.settings;
    final seasons = theme == BookTheme.seasons;
    final between = seasons && origin is DetailPage;
    final series = destination is DetailPage && destination.series;
    final lower = (push ? from : to).widget as CoverHero;
    final upper = (push ? to : from).widget as CoverHero;
    return AnimatedBuilder(
      animation: animation,
      // 同一本书始终使用列表已加载的图片。切书后用两层叠化，避免中途透出背景。
      child: lower.coverId == upper.coverId
          ? lower.image
          : Stack(
              fit: StackFit.expand,
              children: [
                lower.image,
                FadeTransition(opacity: animation, child: upper.image),
              ],
            ),
      builder: (_, image) {
        final t = animation.value;
        final corners = BorderRadius.lerp(lower.corners, upper.corners, t)!;
        final cover = ClipRRect(borderRadius: corners, child: image);
        if (theme == null || theme == BookTheme.plain) return cover;
        final lift = math.sin(math.pi * t);
        final folio = theme == BookTheme.folio;
        final shadow = switch (theme) {
          BookTheme.plain => Colors.transparent,
          BookTheme.lantern => const Color(0xff1c3225),
          BookTheme.seasons => series ? const Color(0xff81501e) : const Color(0xff274f46),
          BookTheme.folio => const Color(0xff482619),
          BookTheme.orrery => const Color(0xff332054),
          BookTheme.petal => const Color(0xff723c49),
          BookTheme.jade => const Color(0xff214846),
          BookTheme.tide => const Color(0xff05233b),
        };
        return Transform.rotate(
          angle:
              (between
                  ? (series ? .074 : -.074)
                  : folio
                  ? .042
                  : -.038) *
              lift,
          child: Transform.scale(
            scale: 1 + (between ? .095 : .045) * lift,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: corners,
                boxShadow: [
                  BoxShadow(
                    color: shadow.withValues(alpha: .32 * lift),
                    blurRadius: 22,
                    offset: Offset(0, 12 * lift),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: switch (theme) {
                  BookTheme.plain => null,
                  BookTheme.lantern => LanternFlight(t, series: series),
                  BookTheme.seasons => SeasonCoverFlight(t, series: series, between: between),
                  BookTheme.folio => FolioBookEdge(t, corners),
                  BookTheme.orrery => CoverOrbit(t, front: false),
                  BookTheme.petal => FallingPetals(t),
                  BookTheme.jade => JadeCoverRipple(t),
                  BookTheme.tide => _TideWake(t),
                },
                foregroundPainter: theme == BookTheme.orrery ? CoverOrbit(t, front: true) : null,
                child: cover,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TideWake extends CustomPainter {
  final double t;
  const _TideWake(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final strength = math.sin(math.pi * t);
    final brush = Paint()..style = PaintingStyle.stroke;
    final center = Offset(size.width * .5, size.height * .86);
    for (final i in [0, 1]) {
      final width = size.width * (1.05 + t * .9 - .24 * i);
      brush
        ..strokeWidth = 1.6 - i * .6
        ..color = Color.fromRGBO(110, 216, 238, strength * .75);
      canvas.drawOval(Rect.fromCenter(center: center, width: width, height: width * .25), brush);
    }
    for (var i = 0; i < 8; i++) {
      final dx = 8 + (i * 13 % 23) + 7 * math.sin(i + t * 4);
      final point = Offset(i.isEven ? -dx : size.width + dx, size.height * (.95 - .09 * i - .38 * t));
      final r = 2.0 + i % 3 * 1.4;
      brush
        ..strokeWidth = 1
        ..color = Color.fromRGBO(83, 193, 220, strength * .84);
      canvas.drawCircle(point, r, brush);
      brush.color = Color.fromRGBO(255, 255, 255, strength);
      canvas.drawArc(Rect.fromCircle(center: point, radius: r * .73), math.pi, 1.4, false, brush);
    }
  }

  @override
  bool shouldRepaint(_TideWake old) => t != old.t;
}

class KomgaThumbView extends StatelessWidget {
  final KomgaThumbVo vo;
  final double width;
  final double? height;
  final BorderRadius borderRadius;
  final String? heroTag;
  final KomgaThumbVo? loadingCover;

  const KomgaThumbView({
    super.key,
    required this.vo,
    required this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
    this.heroTag,
    this.loadingCover,
  });

  static Map<String, String> get _headers {
    final headers = <String, String>{};
    // 获取 remember-me cookie
    final rememberMeCookieStr = GlobalConstant.instance.commonBox.get('rememberMeCookie') as String?;
    if (rememberMeCookieStr != null && rememberMeCookieStr.isNotEmpty) {
      headers['Cookie'] = rememberMeCookieStr;
    }
    return headers;
  }

  String get url => vo.url;

  static void preload(BuildContext context, String url) {
    final global = GlobalConstant.instance;
    if (global.failedThumbnailUrls.contains(url) || global.isThumbnailMissing(url)) return;
    precacheImage(ExtendedImage.network(url, headers: _headers).image, context);
  }

  Future<void> _recordThumbnailFailure() async {
    final global = GlobalConstant.instance;
    if (!global.failedThumbnailUrls.add(url)) return;
    // ExtendedImage 丢弃 HTTP 状态码，失败后用 HEAD 确认是否缺少封面。
    try {
      await DioClient.instance.head<void>(url, options: Options(headers: _headers));
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        await global.markThumbnailMissing(url);
      }
    }
  }

  /// 判断是否是本地文件路径
  bool get _isLocalFile {
    return url.startsWith('file://') ||
        (url.startsWith('/') && !url.startsWith('http')) ||
        (Platform.isWindows && url.contains(':') && !url.startsWith('http'));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final placeholder = colorScheme.surfaceContainer;

    final reduced = MediaQuery.disableAnimationsOf(context);
    Widget completed(ExtendedImageState state) {
      final image = state.completedWidget;
      if (reduced || state.wasSynchronouslyLoaded || loadingCover != null) return image;
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: UiMotion.quick,
        curve: Curves.easeOut,
        child: image,
        builder: (_, value, child) => Opacity(opacity: value, child: child),
      );
    }

    Widget image;

    if (_isLocalFile) {
      // 本地文件
      final filePath = url.startsWith('file://') ? url.substring(7) : url;
      final file = File(filePath);

      image = ExtendedImage.file(
        file,
        width: width,
        height: height,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        loadStateChanged: (state) {
          switch (state.extendedImageLoadState) {
            case LoadState.loading:
              return Container(
                width: width,
                height: height,
                color: placeholder,
                alignment: Alignment.center,
                child: DelayedLoading(key: ValueKey(url), child: const LoadingBooks()),
              );
            case LoadState.completed:
              return completed(state);
            case LoadState.failed:
              return DefaultCover(width: width, height: height);
          }
        },
      );
    } else if (url == GlobalConstant.defaultThumbnailUrl ||
        GlobalConstant.instance.failedThumbnailUrls.contains(url) ||
        GlobalConstant.instance.isThumbnailMissing(url)) {
      image = DefaultCover(width: width, height: height);
    } else {
      // 网络图片
      image = ExtendedImage.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        headers: _headers,
        gaplessPlayback: true,
        loadStateChanged: (state) {
          final tempHeight = height ?? width * 1.414;
          switch (state.extendedImageLoadState) {
            case LoadState.loading:
              if (loadingCover case final previous?) {
                return KomgaThumbView(vo: previous, width: width, height: tempHeight);
              }
              final progress = state.loadingProgress;
              final total = progress?.expectedTotalBytes ?? 0;
              return Container(
                width: width,
                height: tempHeight,
                color: placeholder,
                child: DelayedLoading(
                  key: ValueKey(url),
                  child: Stack(
                    children: [
                      const Center(child: LoadingBooks()),
                      if (progress != null && total > 0)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: LinearProgressIndicator(
                            value: progress.cumulativeBytesLoaded / total,
                            color: colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            case LoadState.completed:
              return completed(state);
            case LoadState.failed:
              _recordThumbnailFailure();
              return DefaultCover(width: width, height: tempHeight);
          }
        },
      );
    }
    final child = Stack(
      children: [
        image,
        if (vo.showCount > 0)
          CoverBadge('${vo.showCount}', unread: true)
        else if (vo.isUnread)
          const CoverBadge('', unread: true),
      ],
    );

    if (heroTag != null) {
      return CoverHero(tag: heroTag!, coverId: vo.bookId ?? url, corners: borderRadius, image: image, child: child);
    }
    return borderRadius == BorderRadius.zero ? child : ClipRRect(borderRadius: borderRadius, child: child);
  }
}

class DefaultCover extends StatelessWidget {
  final double? width;
  final double? height;

  const DefaultCover({super.key, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final theme = BookTheme.of(context);
    return SizedBox(
      width: width,
      height: height,
      child: ColoredBox(
        color: theme.paper(dark),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: FittedBox(child: theme.ornament('volume', dark, width: 400, height: 222)),
        ),
      ),
    );
  }
}

class CoverBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool unread;
  final bool compact;

  const CoverBadge(this.label, {super.key, this.icon, this.unread = false, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ink = unread ? colors.tertiaryFixed : Colors.white;
    return Positioned(
      top: 0,
      right: 0,
      child: IgnorePointer(
        child: Container(
          padding: compact ? const EdgeInsets.fromLTRB(9, 2, 4, 10) : const EdgeInsets.fromLTRB(16, 6, 8, 20),
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topRight,
              radius: 1,
              colors: [colors.scrim.withValues(alpha: .76), colors.scrim.withValues(alpha: .5), Colors.transparent],
              stops: const [0, .52, 1],
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (unread) Icon(Icons.circle, size: label.isEmpty ? 9 : 6, color: colors.tertiary, semanticLabel: '未读'),
              if (icon != null) Icon(icon, size: 13, color: ink),
              if (label.isNotEmpty) ...[
                if (unread || icon != null) const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: ink,
                    fontSize: compact ? 10 : 12,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    shadows: const [Shadow(color: Colors.black54, blurRadius: 3)],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
