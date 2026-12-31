import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'dart:ui' as ui;

import 'package:easy_refresh/easy_refresh.dart' as er;
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:flutter/services.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/router/detail_page.dart';

import '../global_constant.dart';
import 'title_bar.dart' show WindowCaption;

part 'theme_scenery.dart';
part 'theme_lantern.dart';
part 'lantern_navigation.dart';
part 'lantern_refresh.dart';
part 'lantern_details.dart';
part 'lantern_motion.dart';
part 'lantern_places.dart';
part 'theme_refresh.dart';
part 'reader_trim.dart';
part 'season_pond.dart';
part 'season_bank.dart';
part 'season_places.dart';
part 'season_trim.dart';
part 'theme_canopy.dart';
part 'theme_ornaments.dart';
part 'theme_places.dart';
part 'theme_jade.dart';
part 'jade_motion.dart';
part 'theme_petal.dart';
part 'petal_garden.dart';
part 'petal_motion.dart';
part 'theme_orrery.dart';
part 'orrery_motion.dart';
part 'theme_tide.dart';
part 'tide_places.dart';
part 'tide_motion.dart';
part 'theme_folio.dart';
part 'folio_motion.dart';
part 'folio_rooms.dart';
part 'folio_cat.dart';
part 'folio_places.dart';
part 'folio_cuts.dart';

class NavigationBackdrop extends StatelessWidget {
  final Widget child;
  final double bottomInset;
  final Ornament scene;
  const NavigationBackdrop({super.key, required this.child, this.bottomInset = 0, this.scene = Ornament.home});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overlay = theme.brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: DetailPage.backdrop(
        BookBackdrop(
          bottomInset: bottomInset,
          scene: scene,
          child: Theme(
            data: theme.copyWith(scaffoldBackgroundColor: Colors.transparent),
            child: WindowCaption.wrap(child),
          ),
        ),
      ),
    );
  }
}

class BookBackdrop extends StatelessWidget {
  final Widget child;
  final double bottomInset;
  final bool panel;
  final Alignment? readerSide;
  final Ornament scene;
  const BookBackdrop({
    super.key,
    required this.child,
    this.bottomInset = 0,
    this.panel = false,
    this.readerSide,
    this.scene = Ornament.home,
  });

  @override
  Widget build(BuildContext context) {
    final style = BookTheme.of(context);
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    if (style == BookTheme.plain) {
      return panel
          ? GlassSurface(tone: GlassTone.overlay, radius: 0, child: child)
          : ColoredBox(color: style.paper(dark), child: child);
    }
    final art = _Scenery(style, dark, panel ? _Scene.panel : _Scene.page, ornament: scene, bottomInset: bottomInset);
    final animate = !panel && _HomeBackdrop.scenes.contains(scene) && !MediaQuery.disableAnimationsOf(context);
    final background = panel && style == BookTheme.lantern
        ? _LanternPanelCorner(readerSide)
        : readerSide != null
        ? CustomPaint(painter: readerDecoration(context, readerSide!))
        : animate
        ? _HomeBackdrop(art, key: ValueKey(style))
        : _stillScene(art);
    final landscape = Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: IgnorePointer(child: background)),
        if (!panel && readerSide == null) const Positioned.fill(child: IgnorePointer(child: _StaticArt(_Silk()))),
        // 用滚动物理回弹代替 Android 的整层拉伸，避免玻璃失去背景采样。
        ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            overscroll: false,
            physics: Theme.of(context).platform == TargetPlatform.android ? const BouncingScrollPhysics() : null,
          ),
          child: child,
        ),
      ],
    );
    if (panel) return GlassSurface(tone: GlassTone.overlay, radius: 0, child: landscape);
    return DecoratedBox(decoration: _pagePaper(style, dark), child: landscape);
  }
}

BoxDecoration _pagePaper(BookTheme style, bool dark) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: switch (style) {
      BookTheme.plain => List.filled(3, style.paper(dark)),
      BookTheme.lantern => dark
          ? const [Color(0xff19362f), Color(0xff112623), Color(0xff15211d)]
          : const [Color(0xffdae3d3), Color(0xfffaf8ed), Color(0xffdcd9bf)],
      BookTheme.seasons =>
        dark
            ? const [Color(0xff23383b), Color(0xff15242a), Color(0xff2c3239)]
            : const [Color(0xffefe6ce), Color(0xfffffaee), Color(0xfff0dfbd)],
      BookTheme.folio =>
        dark
            ? const [Color(0xff34251c), Color(0xff211b19), Color(0xff412616)]
            : const [Color(0xffefe2ca), Color(0xfffcf4e6), Color(0xffe9cca0)],
      BookTheme.tide =>
        dark
            ? const [Color(0xff112641), Color(0xff0b1b31), Color(0xff133257)]
            : const [Color(0xffcbe6f7), Color(0xffe5f2f4), Color(0xffe1edf7)],
      BookTheme.jade =>
        dark
            ? const [Color(0xFF182636), Color(0xFF121924), Color(0xFF222333)]
            : const [Color(0xFFE4F0EF), Color(0xFFFFFAF1), Color(0xFFF5E4D6)],
      BookTheme.orrery =>
        dark
            ? const [Color(0xff25213e), Color(0xff15162c), Color(0xff33264b)]
            : const [Color(0xffece7f7), Color(0xfffcf9f4), Color(0xffe1def7)],
      BookTheme.petal =>
        dark
            ? const [Color(0xff39202e), Color(0xff241923), Color(0xff402339)]
            : const [Color(0xffffe8e9), Color(0xfffffaf4), Color(0xfffadce2)],
    },
    stops: const [0, .53, 1],
  ),
);

/// 列表项和面板内的分组共用玻璃卡片的颜色，不重复模糊背景。
extension CardPalette on ColorScheme {
  Color get cardEdge => primary.withValues(alpha: brightness == Brightness.dark ? .18 : .15);
  Color get cardTint => Color.lerp(surface, primary, brightness == Brightness.dark ? .13 : .09)!;
  Color get cardFill => cardTint.withValues(alpha: brightness == Brightness.dark ? .76 : .60);

  ButtonStyle get sectionActionStyle => TextButton.styleFrom(
    foregroundColor: primary,
    backgroundColor: cardTint.withValues(alpha: .86),
    shape: cardShape(9),
    minimumSize: const Size(0, 28),
    visualDensity: VisualDensity.standard,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
  );

  RoundedRectangleBorder cardShape(double radius, {bool selected = false}) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: selected ? BorderSide(color: primary, width: 1.5) : BorderSide(color: cardEdge, width: .8),
  );
}

enum GlassTone { card, bar, navigation, overlay }

class GlassSurface extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final GlassTone tone;

  final Ornament? ornament;

  const GlassSurface({
    super.key,
    required this.child,
    this.tone = GlassTone.card,
    this.radius = 18,
    this.padding = EdgeInsets.zero,
    this.ornament,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final card = tone == GlassTone.card;
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    if (BookTheme.of(context) == BookTheme.plain) {
      return Material(
        color: colors.surfaceContainerLow,
        clipBehavior: radius > 0 ? Clip.antiAlias : Clip.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: radius > 0 ? BorderSide(color: colors.outlineVariant) : BorderSide.none,
        ),
        child: Padding(padding: padding, child: child),
      );
    }
    final alpha = switch (tone) {
      GlassTone.card => dark ? .63 : .54,
      GlassTone.bar => dark ? .74 : .64,
      GlassTone.navigation => lantern ? .83 : dark ? .70 : .62,
      GlassTone.overlay => lantern ? .86 : dark ? .78 : .70,
    };
    final rounded = radius > 0;
    final corners = BorderRadius.circular(radius);
    final edge = switch (tone) {
      GlassTone.card when lantern => Color(dark ? 0x9cd7b578 : 0x9995632a),
      GlassTone.overlay when lantern => Color(dark ? 0xc9ddb578 : 0xab99662a),
      GlassTone.card => colors.cardEdge,
      GlassTone.navigation => Color.lerp(colors.primary, Colors.white, .72)!.withValues(alpha: dark ? .25 : .85),
      _ => Colors.white.withValues(alpha: dark ? .13 : .66),
    };
    // 在渐变背景的浅色区也要看得出卡片边界，夜间用主题色提亮纸面。
    final (top, bottom) = switch (tone) {
      GlassTone.card || GlassTone.overlay when lantern => dark
          ? (const Color(0xff173d32), const Color(0xff102c26))
          : (const Color(0xfffffaeb), const Color(0xffeef2e2)),
      GlassTone.card => (
        dark ? Color.lerp(colors.surface, colors.primary, .22)! : Colors.white,
        colors.cardTint,
      ),
      GlassTone.navigation when lantern => dark
          ? (const Color(0xff183e34), const Color(0xff112f28))
          : (const Color(0xfff7f7e9), const Color(0xffd3dfc9)),
      GlassTone.navigation => (dark ? colors.surfaceContainerHigh : Colors.white, colors.primaryContainer),
      _ => (colors.surfaceContainerLow, colors.surface),
    };
    final surface = Container(
      decoration: BoxDecoration(
        borderRadius: corners,
        border: rounded ? Border.all(color: edge, width: card ? .8 : 1) : null,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top.withValues(alpha: alpha + .10), bottom.withValues(alpha: alpha - .08)],
        ),
      ),
      child: CustomPaint(
        painter: tone == GlassTone.navigation
            ? _Scenery(BookTheme.of(context), dark, _Scene.navigation, ornament: ornament ?? Ornament.home)
            : card ? cardAccent(context, ornament) : null,
        child: Padding(
          padding: padding,
          child: Material(
            type: MaterialType.transparency,
            child: lantern && tone == GlassTone.overlay && ornament != null
                ? Stack(
                    fit: StackFit.passthrough,
                    children: [
                      const Positioned.fill(child: IgnorePointer(child: _LanternPanelCorner(null))),
                      child,
                    ],
                  )
                : child,
          ),
        ),
      ),
    );
    final glass = ClipRRect(
      borderRadius: corners,
      child: ValueListenableBuilder(
        valueListenable: GlobalConstant.instance.glassBlurListenable,
        child: surface,
        builder: (context, _, child) {
          final sigma = GlobalConstant.instance.glassBlur.factor * (tone == GlassTone.overlay ? 20 : 14);
          final filter = ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
          final enabled = sigma > 0 && DetailPage.blurVisible(context);
          return card
              ? BackdropFilter.grouped(filter: filter, enabled: enabled, child: child)
              : BackdropFilter(filter: filter, enabled: enabled, child: child);
        },
      ),
    );
    if (!rounded) return glass;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: [
          if (card)
            BoxShadow(
              color: (dark ? Colors.black : colors.onSurface).withValues(alpha: dark ? .22 : .10),
              blurStyle: BlurStyle.outer,
              blurRadius: 10,
            )
          else
            BoxShadow(color: colors.shadow.withValues(alpha: dark ? .18 : .07), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: glass,
    );
  }
}

/// 让整张菜单共用一层磨砂，定位、滚动和关闭仍由 PopupMenuButton 处理。
class GlassMenuButton<T> extends PopupMenuButton<T> {
  static const contentPadding = EdgeInsets.symmetric(vertical: 6);
  static const compactHeight = 40.0;

  GlassMenuButton(BuildContext context, {
    super.key,
    required super.child,
    required super.tooltip,
    required List<PopupMenuItem<T>> items,
    super.onSelected,
    super.position,
    super.offset,
    super.constraints,
    super.borderRadius,
  }) : super(
         color: Colors.transparent,
         clipBehavior: Clip.antiAlias,
         menuPadding: EdgeInsets.zero,
         popUpAnimationStyle: UiMotion.dialog(context),
         itemBuilder: (_) => [_GlassMenu<T>(items)],
       );
}

class _GlassMenu<T> extends PopupMenuEntry<T> {
  final List<PopupMenuItem<T>> items;
  const _GlassMenu(this.items);

  @override
  double get height => items.fold(GlassMenuButton.contentPadding.vertical, (sum, item) => sum + item.height);

  @override
  bool represents(T? value) => items.any((item) => item.represents(value));

  @override
  State<_GlassMenu<T>> createState() => _GlassMenuState<T>();
}

class _GlassMenuState<T> extends State<_GlassMenu<T>> {
  final _selectedKey = GlobalKey();
  late final _selected = widget.items.whereType<CheckedPopupMenuItem<T>>().where((item) => item.checked).firstOrNull;

  @override
  void initState() {
    super.initState();
    if (_selected == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selected = _selectedKey.currentContext;
      if (selected != null) Scrollable.ensureVisible(selected, alignment: .5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final artwork = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: const LinearGradient(
        colors: [Colors.transparent, Color(0x24FFFFFF), Color(0x99FFFFFF)],
        stops: [0, .35, 1],
      ).createShader,
      child: Image.asset(
        BookTheme.of(context).themeCover(dark),
        fit: BoxFit.cover,
        alignment: const Alignment(0, .45),
        excludeFromSemantics: true,
      ),
    );
    return GlassSurface(
      tone: GlassTone.overlay,
      radius: 0,
      child: Stack(
        children: [
          if (BookTheme.of(context) != BookTheme.plain)
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerRight,
                widthFactor: .68,
                child: artwork,
              ),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .55),
            child: SingleChildScrollView(
              primary: false,
              padding: GlassMenuButton.contentPadding,
              child: ListTileTheme.merge(
                minTileHeight: GlassMenuButton.compactHeight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in widget.items)
                      if (item == _selected) KeyedSubtree(key: _selectedKey, child: item) else item,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 远鹤平展双翼，空状态的单鹤保留较清晰的羽色。
enum _Crane { near, far, illustration }

void _crane(Canvas canvas, bool dark, _Crane pose) {
  final far = pose == _Crane.far;
  final illustration = pose == _Crane.illustration;
  final ink = Color(dark ? 0xff78959f : 0xff426865)
      .withValues(alpha: illustration ? .91 : far ? .51 : .72);
  final feather = illustration
      ? Color(dark ? 0xffc7d9d9 : 0xfffffaec)
      : Color(dark ? 0xff9ab1b7 : 0xfffff5dc).withValues(alpha: far ? .55 : .82);
  final brush = Paint()..color = ink;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..color = ink;
  canvas.drawLine(const Offset(-8, 1), const Offset(-42, 7), stroke);
  canvas.drawLine(const Offset(-8, 1), const Offset(-39, 9), stroke);
  final wing = Path()
    ..moveTo(7, 1)
    ..cubicTo(-1, -20, -12, -15, -28, -35)
    ..quadraticBezierTo(-27, -25, -21, -21)
    ..lineTo(-30, -27)
    ..quadraticBezierTo(-27, -19, -20, -16)
    ..lineTo(-29, -19)
    ..quadraticBezierTo(-23, -6, -5, 3)
    ..close();
  canvas.save();
  canvas.scale(far ? .96 : .72, far ? -.86 : -.68);
  canvas.drawPath(wing, brush);
  canvas.scale(.74, .71);
  canvas.drawPath(wing, brush..color = feather);
  canvas.restore();
  final body = Path()
    ..moveTo(-19, 3)
    ..quadraticBezierTo(-6, -7, 9, -2)
    ..cubicTo(18, 1, 27, -7, 36, -5)
    ..quadraticBezierTo(25, -1, 11, 3)
    ..quadraticBezierTo(2, 8, -19, 3);
  canvas.drawPath(body, brush);
  if (illustration) canvas.drawPath(body, stroke..strokeWidth = .52);
  canvas.save();
  if (far) canvas.scale(1.14, .42);
  canvas.drawPath(wing, brush..color = ink);
  canvas.scale(.78, .94);
  canvas.drawPath(wing, brush..color = feather);
  if (illustration) canvas.drawPath(wing, stroke..strokeWidth = .46);
  canvas.restore();
  canvas.drawPath(
    Path()
      ..moveTo(12, 2)
      ..quadraticBezierTo(26, -4, 35, -5),
    stroke..strokeWidth = 2,
  );
  canvas.drawCircle(const Offset(35, -5), 2.8, brush..color = ink);
  canvas.drawOval(const Rect.fromLTWH(32.5, -8.5, 5, 2.8), brush..color = Color(illustration ? 0xffc86044 : 0x99bf7353));
  canvas.drawPath(
    Path()
      ..moveTo(37, -6)
      ..lineTo(50, -5)
      ..lineTo(37, -3.5),
    brush..color = ink,
  );
}

final _gull = Path()
  ..moveTo(-6, -2)
  ..quadraticBezierTo(-2, -2, 0, 1)
  ..quadraticBezierTo(2, -3, 6, -4);

LinearGradient jadeGradient(ColorScheme colors) {
  final dark = colors.brightness == Brightness.dark;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.lerp(colors.primary, dark ? Colors.white : colors.onSurface, .28)!,
      colors.primary,
      Color.lerp(colors.primary, colors.secondary, .34)!,
    ],
  );
}

ButtonStyle jadeButtonStyle(ColorScheme colors, {bool compact = false}) => FilledButton.styleFrom(
  padding: compact ? const EdgeInsets.symmetric(horizontal: 12) : null,
  elevation: 2,
  shadowColor: colors.primary.withValues(alpha: .4),
  backgroundBuilder: (context, states, child) {
    if (states.contains(WidgetState.disabled)) return child!;
    final style = BookTheme.of(context);
    if (style == BookTheme.plain) return child!;
    final dark = colors.brightness == Brightness.dark;
    return Ink(
      decoration: BoxDecoration(
        gradient: jadeGradient(colors),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white24),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: CustomPaint(
          painter: style == BookTheme.jade ? _ButtonHills(dark) : _Scenery(style, dark, _Scene.button),
          child: child,
        ),
      ),
    );
  },
).copyWith(
  overlayColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.pressed)) return Colors.black12;
    if (states.contains(WidgetState.hovered)) return Colors.white.withValues(alpha: .08);
    if (states.contains(WidgetState.focused)) return colors.onPrimary.withValues(alpha: .12);
    return null;
  }),
);

class _ButtonHills extends CustomPainter {
  final bool dark;
  const _ButtonHills(this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final width = (w * .36).clamp(0.0, 124.0);
    canvas.translate(w - width, h);
    canvas.scale(width / 100, -h / 48);
    final mist = dark ? const Color(0xFF166563) : const Color(0xFFB7F1DC);
    final far = Path()
      ..moveTo(0, 0)
      ..cubicTo(21, 2, 27, 13, 42, 11)
      ..cubicTo(59, 9, 64, 25, 76, 22)
      ..cubicTo(87, 19, 93, 30, 100, 31)
      ..lineTo(100, 0);
    canvas.drawPath(far, Paint()..color = mist.withValues(alpha: .16));

    final ridge = Path()
      ..moveTo(28, 0)
      ..cubicTo(53, 3, 56, 13, 73, 12)
      ..cubicTo(86, 11, 90, 18, 100, 21);
    final brush = Paint()..color = mist.withValues(alpha: .24);
    canvas.drawPath(Path.from(ridge)..lineTo(100, 0), brush);
    brush
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9
      ..color = dark ? const Color(0xFFFFE7AD) : const Color(0xC0FFDA94);
    canvas.drawPath(ridge, brush);
  }

  @override
  bool shouldRepaint(_ButtonHills old) => old.dark != dark;
}

CustomPainter coverDecoration(BuildContext context, double width, double top) {
  final style = BookTheme.of(context);
  final colors = Theme.of(context).colorScheme;
  return style == BookTheme.jade
      ? _BookRipples(colors, width, top)
      : _Scenery(style, colors.brightness == Brightness.dark, _Scene.cover,
          cover: Rect.fromLTWH(18, top, width, width * 1.414));
}

class _BookRipples extends CustomPainter {
  final ColorScheme colors;
  final double coverWidth;
  final double top;
  const _BookRipples(this.colors, this.coverWidth, this.top);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final base = Offset(18 + coverWidth / 2, top + coverWidth * 1.414 - 4);
    final brush = Paint()
      ..style = PaintingStyle.stroke
      ..shader = LinearGradient(
        colors: [colors.primary.withValues(alpha: 0), colors.primary, colors.primary, colors.primary.withValues(alpha: 0)],
        stops: const [0, .14, .7, 1],
      ).createShader(Rect.fromLTWH(0, 0, coverWidth + 56, size.height));
    for (var i = 0; i < 4; i++) {
      final width = coverWidth * (1.14 + .32 * i);
      canvas.drawOval(
        Rect.fromCenter(center: base, width: width, height: 16 + i * 10),
        brush..color = colors.primary.withValues(alpha: .16 - .035 * i),
      );
    }
  }

  @override
  bool shouldRepaint(_BookRipples old) => old.colors != colors || old.coverWidth != coverWidth || old.top != top;
}

class BookSectionHeading extends StatelessWidget {
  final String title;
  final Widget? action;

  final Ornament ornament;

  const BookSectionHeading(this.title, {super.key, this.action, this.ornament = Ornament.home});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    final markWidth = BookTheme.of(context) == BookTheme.plain ? 0.0 : 112.0;
    return Row(
      children: [
        Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colors.onSurface)),
        const SizedBox(width: 12),
        Expanded(
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              Padding(
                padding: EdgeInsets.only(right: markWidth + (action == null ? 0 : kMinInteractiveDimension)),
                child: Divider(color: lantern ? BookTheme.lantern.ink(colors.brightness == Brightness.dark).withAlpha(130)
                    : colors.onSurface.withValues(alpha: .13)),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ?action,
                  Flexible(
                    child: FittedBox(
                      child: lantern ? LanternTrim(ornament) : ThemeMark(ornament, size: const Size(112, 28)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class BookOrnament extends StatelessWidget {
  final Size size;
  final BookTheme? cover;
  final String? kind;

  const BookOrnament(this.size, {super.key, this.cover, this.kind});

  @override
  Widget build(BuildContext context) {
    final theme = cover ?? BookTheme.of(context);
    final dark = cover != null || Theme.brightnessOf(context) == Brightness.dark;
    if (cover == BookTheme.lantern) return _LanternSeal(Ornament.windowBar, size);
    if (theme == BookTheme.jade && kind == null) {
      return CustomPaint(
        size: size,
        painter: LandscapePainter(dark, panorama: cover != null),
      );
    }
    if (cover != null) return CustomPaint(size: size, painter: _Scenery(theme, dark, _Scene.caption));
    return theme.ornament(kind ?? 'chapter', dark, width: size.width, height: size.height);
  }
}

class LandscapePainter extends CustomPainter {
  final bool dark;
  final bool panorama;
  const LandscapePainter(this.dark, {this.panorama = false});

  @override
  void paint(Canvas canvas, Size size) {
    final end = panorama ? 320.0 : 160.0;
    canvas.scale(size.width / end, size.height / 40);
    final paint = Paint();
    final mist = dark ? const Color(0xFF93B8D8) : const Color(0xFF3F8283);
    canvas.drawCircle(
      const Offset(111, 14),
      9,
      paint..color = dark ? const Color(0xFFF9DCA0) : const Color(0xFFF0A16B),
    );
    final far = Path()
      ..moveTo(0, 38)
      ..cubicTo(30, 36, 34, 17, 57, 26)
      ..cubicTo(69, 30, 82, 8, 96, 14)
      ..cubicTo(109, 20, 113, 26, 130, 17)
      ..quadraticBezierTo(146, 7, 160, 16);
    // 标题栏右侧的山势逐渐降低，给窗口按钮留出清晰的轮廓。
    if (panorama) {
      far
        ..cubicTo(178, 28, 192, 19, 208, 26)
        ..cubicTo(234, 36, 247, 13, 271, 22)
        ..cubicTo(292, 30, 304, 26, 320, 16);
    }
    far
      ..lineTo(end, 40)
      ..lineTo(0, 40)
      ..close();
    canvas.drawPath(far, paint..color = mist.withValues(alpha: .18));
    final near = Path()
      ..moveTo(0, 40)
      ..cubicTo(37, 39, 57, 18, 80, 26)
      ..cubicTo(101, 34, 112, 16, 132, 24)
      ..quadraticBezierTo(144, 31, 160, 24);
    if (panorama) {
      near
        ..cubicTo(182, 14, 196, 37, 231, 30)
        ..cubicTo(257, 24, 284, 39, 320, 24);
    }
    near
      ..lineTo(end, 40)
      ..close();
    canvas.drawPath(near, paint..color = mist.withValues(alpha: .3));
    final ridge = Path()
      ..moveTo(33, 40)
      ..cubicTo(61, 28, 86, 41, 113, 31)
      ..cubicTo(128, 25, 144, 36, 160, 28);
    if (panorama) {
      ridge
        ..cubicTo(178, 19, 199, 39, 242, 35)
        ..cubicTo(275, 32, 296, 39, 320, 30);
    }
    ridge
      ..lineTo(end, 40)
      ..close();
    canvas.drawPath(ridge, paint..color = mist.withValues(alpha: .45));
    paint
      ..color = dark ? const Color(0xFFA6BECF) : const Color(0xFF536D70)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.25;
    final bird = Path()
      ..moveTo(-4, -2)
      ..quadraticBezierTo(-1, -2, 0, 0)
      ..quadraticBezierTo(1, -3, 4, -3);
    for (final point in const [Offset(48, 10), Offset(60, 15), Offset(67, 6)]) {
      canvas.drawPath(bird.shift(point), paint);
    }
  }

  @override
  bool shouldRepaint(LandscapePainter oldDelegate) => oldDelegate.dark != dark || oldDelegate.panorama != panorama;
}

class LandscapeBanner extends StatelessWidget {
  final String title;
  final String? subtitle;

  final Ornament ornament;

  const LandscapeBanner(this.title, {super.key, this.subtitle, this.ornament = Ornament.home});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BannerArt(
        style: BookTheme.of(context),
        ornament: ornament,
        child: Container(
          width: double.infinity,
          padding: BookTheme.of(context) == BookTheme.plain
              ? const EdgeInsets.all(16)
              : const EdgeInsets.fromLTRB(20, 21, 20, 64),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(
                widthFactor: .72,
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: colors.onSurface),
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 5),
                Text(subtitle!, style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant, letterSpacing: .5)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Lake extends CustomPainter {
  final bool dark;
  const _Lake(this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint();
    final sun = dark ? const Color(0xFFFFE5B0) : const Color(0xFFF29A58);
    final center = Offset(w * .8, h * .35);
    paint.shader = RadialGradient(
      colors: [sun.withValues(alpha: dark ? .14 : .32), sun.withValues(alpha: 0)],
    ).createShader(Rect.fromCircle(center: center, radius: h * .69));
    canvas.drawRect(Offset.zero & size, paint);
    paint.shader = null;
    canvas.drawCircle(center, h * .135, paint..color = sun);

    canvas.scale(w / 360, h / 144);
    final ink = dark ? const Color(0xFF0F2332) : const Color(0xFF236962);
    final haze = dark ? const Color(0xFF54768B) : const Color(0xFFA9CFC1);
    final far =
        Path()
          ..moveTo(0, 106)
          ..quadraticBezierTo(60, 78, 112, 89)
          ..cubicTo(164, 102, 184, 51, 212, 61)
          ..cubicTo(237, 71, 248, 43, 272, 62)
          ..cubicTo(313, 95, 309, 27, 360, 28)
          ..lineTo(360, 111)
          ..lineTo(0, 111)
          ..close();
    canvas.drawPath(far, paint..color = haze.withValues(alpha: .58));
    final ridge =
        Path()
          ..moveTo(0, 91)
          ..cubicTo(60, 98, 75, 82, 130, 98)
          ..cubicTo(172, 110, 214, 60, 244, 74)
          ..cubicTo(282, 95, 322, 46, 360, 60)
          ..lineTo(360, 112)
          ..lineTo(0, 112)
          ..close();
    canvas.drawPath(ridge, paint..color = haze);
    final water = const Rect.fromLTWH(0, 104, 360, 40);
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: dark ? const [Color(0xFF486A7F), Color(0xFF213D51)] : const [Color(0xFFDEEBE0), Color(0xFF8CC2BA)],
    ).createShader(water);
    canvas.drawRect(water, paint);
    paint.shader = null;
    for (final (x, y, len) in const [
      (251.0, 107.0, 39.0),
      (260.0, 111.0, 22.0),
      (267.0, 116.0, 30.0),
      (257.0, 122.0, 16.0),
      (126.0, 111.0, 54.0),
      (169.0, 124.0, 41.0),
      (104.0, 136.0, 30.0),
    ]) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x + len, y),
        paint
          ..color = (x > 240 ? sun : Colors.white).withValues(alpha: .5)
          ..strokeWidth = 1.1,
      );
    }
    final shore =
        Path()
          ..moveTo(0, 83)
          ..quadraticBezierTo(41, 86, 80, 106)
          ..lineTo(133, 119)
          ..lineTo(0, 119)
          ..close()
          ..moveTo(360, 66)
          ..cubicTo(288, 73, 290, 101, 191, 104)
          ..lineTo(360, 104)
          ..close();
    canvas.drawPath(shore, paint..color = Color.lerp(haze, ink, .58)!);
    final trees = Path();
    for (final (x, y, t) in const [
      (6.0, 112.0, 47.0),
      (22.0, 116.0, 34.0),
      (34.0, 120.0, 38.0),
      (54.0, 124.0, 29.0),
      (62.0, 127.0, 18.0),
      (316.0, 129.0, 26.0),
      (333.0, 131.0, 46.0),
      (352.0, 127.0, 63.0),
    ]) {
      for (var i = 0; i < 3; i++) {
        final top = y - t + i * t * .22;
        trees
          ..moveTo(x, top)
          ..lineTo(x - t * .19, top + t * .55)
          ..lineTo(x + t * .19, top + t * .55)
          ..close();
      }
    }
    trees
      ..moveTo(0, 111)
      ..quadraticBezierTo(62, 128, 147, 144)
      ..lineTo(0, 144)
      ..close()
      ..moveTo(360, 108)
      ..quadraticBezierTo(310, 129, 208, 144)
      ..lineTo(360, 144)
      ..close();
    canvas.drawPath(trees, paint..color = ink);
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4
      ..color = dark ? Colors.white70 : ink;
    for (final p in const [Offset(231, 18), Offset(246, 25), Offset(258, 13)]) {
      final bird =
          Path()
            ..moveTo(-5, -2)
            ..quadraticBezierTo(-1, -2, 0, 0)
            ..quadraticBezierTo(1, -3, 5, -3);
      canvas.drawPath(bird.shift(p), paint);
    }
  }

  @override
  bool shouldRepaint(_Lake oldDelegate) => dark != oldDelegate.dark;
}
