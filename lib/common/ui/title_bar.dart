import 'dart:io' show Platform;
import 'dart:ui' show AppExitType;

import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart' show CoverCaptionPainter;
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/helper/screen_util.dart';

/// @author illusion
/// @createdOn 2021/04/04

class TitleBar extends StatelessWidget {
  final String title;
  final VoidCallback? onBackButtonTap;
  final List<Widget>? actions;
  final bool singleLine;
  final Widget Function(Text title)? titleBuilder;

  const TitleBar({super.key, required this.title, this.onBackButtonTap, this.actions, this.singleLine = false, this.titleBuilder});

  static const _height = 54.0;
  static const _side = 48.0;
  static const _padding = 10.0;
  static final _titleStyle = platformTextStyle(fontSize: 17, fontWeight: FontWeight.w600);

  static bool titleOverflows(BuildContext context, String title, double width) {
    final painter = TextPainter(
      ellipsis: '…',
      text: TextSpan(text: title, style: DefaultTextStyle.of(context).style.merge(_titleStyle)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout(maxWidth: (width - 2 * (_padding + _side + NavigationToolbar.kMiddleSpacing)).clamp(0.0, width));
    final clipped = painter.didExceedMaxLines;
    painter.dispose();
    return clipped;
  }

  static double get totalHeight => _height + ScreenUtil.topPadding;

  static Widget backButton(BuildContext context, VoidCallback onPressed) => IconButton(
    tooltip: '返回',
    style: IconButton.styleFrom(shape: const CircleBorder()),
    icon: BarIcon.back(context),
    onPressed: onPressed,
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Text(
      title,
      style: _titleStyle.copyWith(color: colors.onSurface),
      maxLines: singleLine ? 1 : 2,
      textAlign: TextAlign.center,
      overflow: TextOverflow.ellipsis,
    );
    return Container(
      height: totalHeight,
      padding: EdgeInsets.fromLTRB(_padding, ScreenUtil.topPadding, _padding, 0),
      child: NavigationToolbar(
        leading: SizedBox(
          width: singleLine ? _side : null,
          child: backButton(context, onBackButtonTap ?? () => context.pop()),
        ),
        middle: titleBuilder?.call(text) ?? text,
        trailing: actions == null
            ? (singleLine ? const SizedBox(width: _side) : null)
            : Row(mainAxisSize: MainAxisSize.min, children: actions!),
      ),
    );
  }
}

class BarIcon extends CustomPainter {
  final ColorScheme colors;
  final bool more;

  BarIcon._(this.colors, this.more);

  static Widget back(BuildContext context) =>
      CustomPaint(size: const Size.square(20), painter: BarIcon._(Theme.of(context).colorScheme, false));

  static Widget moreMenu(BuildContext context, {double size = 22}) =>
      CustomPaint(size: Size.square(size), painter: BarIcon._(Theme.of(context).colorScheme, true));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final ink = Paint()..color = colors.primary;
    if (more) {
      canvas.drawCircle(const Offset(4, 12), 2.15, ink);
      canvas.drawCircle(const Offset(20, 12), 2.15, ink);
      canvas.translate(12, 12);
      canvas.rotate(.785398);
      canvas.drawRRect(
        RRect.fromLTRBR(-2.65, -2.65, 2.65, 2.65, const Radius.circular(.9)),
        ink..color = colors.tertiary,
      );
    } else {
      ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(
        Path()
          ..moveTo(16.5, 3)
          ..lineTo(7.5, 12)
          ..lineTo(16.5, 21),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(BarIcon old) => colors != old.colors || more != old.more;
}

/// 窗口拖动和双击由原生标题栏区域处理。
class WindowCaption extends StatelessWidget {
  final String title;
  final BookTheme? frame;
  final bool manga;

  const WindowCaption({super.key, required this.title, this.frame, this.manga = false});

  static String get appTitle =>
      WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'zh' ? 'Komga阅读' : 'Komga Reader';

  static const _controlWidth = 46.0;
  static const _gold = Color(0xfffff3d7);

  // 标题跟随页面，弹窗沿用窗口栏的顶部安全区，按钮始终在最上层。
  static Widget host(BuildContext context, Widget child, {GoRouter? router, String? readerRoute}) {
    if (!enabled) {
      ScreenUtil.init(context);
      return child;
    }
    final media = MediaQuery.of(context);
    final maximized = readerRoute != null
        ? _channel.invokeMethod<bool>('readerControl', 'isMaximized')
        : Platform.isWindows || _wasMaximized != null ? _isMaximized() : null;
    final content = MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(top: height),
        viewPadding: media.viewPadding.copyWith(top: height),
      ),
      child: child,
    );
    if (!Platform.isWindows) return content;

    Widget buttons(String? path) {
      if (path != Routes.mangaReader) {
        return _controls(context, maximized, readerInk: path == Routes.epubReader ? _gold : null);
      }
      final prefs = GlobalConstant.instance;
      return ValueListenableBuilder(
        valueListenable: prefs.commonBox.listenable(keys: [GlobalConstant.mangaNightKey]),
        builder: (context, _, _) => _controls(
          context,
          maximized,
          readerInk: prefs.mangaFixedNightMode ? Colors.white : Theme.of(context).colorScheme.onSurface,
        ),
      );
    }

    final controls = router == null
        ? buttons(readerRoute)
        : ListenableBuilder(
            listenable: router.routerDelegate,
            builder: (_, _) => buttons(router.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation),
          );

    // 单独的 Overlay 供按钮提示使用，页面弹窗和选词菜单留在下方。
    return Stack(
      fit: StackFit.expand,
      children: [
        content,
        Overlay.wrap(
          child: Align(
            alignment: Alignment.topRight,
            child: Material(type: MaterialType.transparency, child: controls),
          ),
        ),
      ],
    );
  }

  static Widget _controls(BuildContext context, Future<bool?>? maximized, {Color? readerInk}) {
    final colors = Theme.of(context).colorScheme;
    final ink = readerInk ?? colors.onSurface;
    Widget control(String action, String label, IconData icon) => SizedBox(
      width: _controlWidth,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: readerInk != null
              ? null
              : RadialGradient(colors: [colors.surface.withAlpha(120), colors.surface.withAlpha(0)], stops: const [.18, 1]),
        ),
        child: IconButton(
          tooltip: label,
          icon: Icon(
            icon,
            size: 17,
            shadows: readerInk == _gold ? const [Shadow(color: Colors.black54, blurRadius: 3)] : null,
          ),
          style: IconButton.styleFrom(
            shape: const RoundedRectangleBorder(),
            foregroundColor: ink,
            hoverColor: action == 'close' ? colors.error.withValues(alpha: .24) : ink.withValues(alpha: .12),
          ),
          onPressed: () {
            final separate = ReaderWindow.contains(context);
            if (action == 'close') {
              separate ? ReaderWindow.close() : closeWindow();
            } else if (separate) {
              _channel.invokeMethod<void>('readerControl', action);
            } else {
              _channel.invokeMethod<void>(action);
            }
          },
        ),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        control('minimize', '最小化', Icons.remove),
        FutureBuilder<bool?>(
          future: maximized,
          builder: (_, snapshot) => snapshot.data == true
              ? control('maximize', '还原', Icons.filter_none_rounded)
              : control('maximize', '最大化', Icons.crop_square_rounded),
        ),
        control('close', '关闭', Icons.close_rounded),
      ],
    );
  }

  static Widget wrap(Widget child, {String? bookTitle, bool manga = false}) {
    if (!enabled) return child;
    final title = bookTitle ?? appTitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bookTitle != null && !manga)
          ValueListenableBuilder(
            valueListenable: GlobalConstant.instance.commonBox.listenable(keys: [GlobalConstant.frameThemeKey]),
            builder: (_, _, _) => WindowCaption(title: title, frame: GlobalConstant.instance.activeFrame),
          )
        else
          WindowCaption(title: title, manga: manga),
        Expanded(
          child: Builder(
            builder: (context) {
              // 弹窗可使用窗口的顶部安全区，页内尺寸已避开窗口栏，不能再扣一次。
              final media = MediaQuery.of(context).removePadding(removeTop: true);
              return MediaQuery(
                data: media.copyWith(size: Size(media.size.width, (media.size.height - height).clamp(0.0, double.infinity))),
                child: Builder(
                  builder: (context) {
                    if (!ReaderWindow.contains(context)) ScreenUtil.init(context);
                    return child;
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static bool get enabled => Platform.isWindows || Platform.isMacOS;
  static final height = Platform.isMacOS ? 32.0 : 38.0;
  static const _channel = MethodChannel('komga/window');
  static Future<void> Function()? beforeClose;

  static Future<void> closeWindow() async {
    try {
      if (ReaderWindow.open) {
        await ReaderWindow.close();
      } else {
        await beforeClose?.call();
      }
    } finally {
      if (Platform.isWindows) {
        await _channel.invokeMethod<void>('close');
      } else {
        await ServicesBinding.instance.exitApplication(AppExitType.required);
      }
    }
  }

  static bool? _wasMaximized;

  static Future<bool?> _isMaximized() async {
    final value = await _channel.invokeMethod<bool>('isMaximized');
    final global = GlobalConstant.instance;
    if (_wasMaximized != null && value != null && global.rememberReaderMaximized && global.readerMaximized != value) {
      global.readerMaximized = value;
    }
    return value;
  }

  static Future<void> beginReading() async {
    if (_wasMaximized != null) return;
    final current = await _isMaximized();
    if (current == null) return;
    final global = GlobalConstant.instance;
    if (global.rememberReaderMaximized) {
      final target = global.readerMaximized;
      await _channel.invokeMethod<void>('setFrameAutosave', false);
      if (target != null && target != current) await _channel.invokeMethod<void>('maximize');
    }
    _wasMaximized = current;
  }

  static Future<void> setRememberMaximized(bool enabled) async {
    GlobalConstant.instance.rememberReaderMaximized = enabled;
    if (_wasMaximized == null) return;
    await _channel.invokeMethod<void>('setFrameAutosave', !enabled);
    if (enabled) await _isMaximized();
  }

  static Future<void> endReading() async {
    final previous = _wasMaximized;
    if (previous == null) return;
    if (!GlobalConstant.instance.rememberReaderMaximized) {
      _wasMaximized = null;
      return;
    }
    final current = await _isMaximized();
    _wasMaximized = null;
    if (current != null && current != previous) await _channel.invokeMethod<void>('maximize');
    await _channel.invokeMethod<void>('setFrameAutosave', true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final reading = frame != null || manga;
    final centered = reading || Platform.isMacOS;
    final reserved = Platform.isWindows ? _controlWidth * 3 : 84.0;
    final style = frame ?? BookTheme.of(context);
    final plain = style == BookTheme.plain;
    final lantern = !manga && style == BookTheme.lantern;
    final ornament = !plain && (frame != null || lantern) && width >= 840;
    final balanced = centered && width > 2 * reserved + 240;
    final margin = balanced ? reserved + (ornament ? 160 : 0) : 16.0;
    final tint = dark ? colors.surface : Color.lerp(colors.surface, Colors.white, .6)!;
    const foil = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xffffdb92), _gold, Color(0xffffd07b)],
    );
    final foilBounds = Rect.fromLTWH(0, 0, 1, MediaQuery.textScalerOf(context).scale(20));
    final wash = switch (frame) {
      != null => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x24fff1c6), Color(0x09fff1c6), Color(0x22000000), Colors.transparent],
        stops: [0, .36, .88, 1],
      ),
      _ => LinearGradient(colors: [tint.withAlpha(122), tint.withAlpha(26), colors.surface.withAlpha(136)]),
    };
    final rule = frame != null ? CoverCaptionPainter.ruleColor : Colors.white.withAlpha(dark ? 38 : 80);
    return Material(
      color: Colors.transparent,
      child: CustomPaint(
        painter: frame == null || plain ? null : CoverCaptionPainter(frame!, dark),
        child: Container(
          height: height,
          decoration: manga
              ? null
              : BoxDecoration(
                  color: plain ? colors.surface : null,
                  gradient: plain ? null : wash,
                  border: Border(bottom: BorderSide(color: plain ? colors.outlineVariant : rule, width: .6)),
                ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ornament)
                Positioned(
                  right: Platform.isWindows ? reserved : 12,
                  bottom: 0,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: lantern ? .94 : .48,
                      child: BookOrnament(Size(156, height - 1), cover: frame ?? BookTheme.lantern),
                    ),
                  ),
                ),
              if (width > 280)
                Padding(
                  padding: EdgeInsets.only(
                    left: !balanced && Platform.isMacOS ? reserved : margin,
                    right: !balanced && Platform.isWindows ? reserved + (ornament ? 160 : 0) : margin,
                  ),
                  child: Row(
                    mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
                    children: [
                      if (!reading) ...[Image.asset('assets/app_icon.png', width: 20, height: 20), const SizedBox(width: 8)],
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: frame == null || plain ? colors.onSurface : null,
                            foreground: frame == null || plain
                                ? null
                                : (Paint()..shader = foil.createShader(foilBounds)),
                            fontSize: reading ? 14 : 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: reading ? 1.2 : .5,
                            shadows: plain ? null : [
                              Shadow(
                                color: frame == null ? colors.surface : Colors.black54,
                                blurRadius: frame == null ? 4 : 2,
                                offset: frame == null ? Offset.zero : const Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
