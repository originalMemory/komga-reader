import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/landscape.dart';

import 'book_theme.dart';

enum AppTab {
  recommendations('推荐', LogicalKeyboardKey.digit1, Ornament.home),
  library('书库', LogicalKeyboardKey.digit2, Ornament.library),
  footprints('足迹', LogicalKeyboardKey.digit3, Ornament.footprints),
  settings('设置', LogicalKeyboardKey.digit4, Ornament.settings);

  const AppTab(this.title, this.key, this.ornament);
  final Ornament ornament;
  final String title;
  final LogicalKeyboardKey key;

  Widget glyph(BuildContext context, bool active, {double? size, Color? color}) {
    final colors = Theme.of(context).colorScheme;
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    final glow = lantern && active && colors.brightness == Brightness.dark;
    final ink = glow ? const Color(0xffffedc9) : color ?? (lantern ? (active ? colors.primary : colors.onSurface) : null);
    final icon = switch (this) {
      recommendations => active ? Icons.explore_rounded : Icons.explore_outlined,
      settings => Icons.tune_rounded,
      library || footprints => null,
    };
    if (icon == null) {
      // 在 ListTile / IconButton 内部读取选中、悬停等状态对应的颜色。
      return Builder(
        builder: (context) {
          final theme = IconTheme.of(context);
          return CustomPaint(
            size: Size.square(size ?? theme.size ?? 24),
            painter: _TabGlyph(this, ink ?? theme.color ?? colors.onSurface, glow),
          );
        },
      );
    }
    return Icon(
      icon,
      size: size,
      color: ink,
      shadows: glow ? const [Shadow(color: Color(0xffffac36), blurRadius: 8)] : null,
    );
  }
}

class _TabGlyph extends CustomPainter {
  final AppTab tab;
  final Color ink;
  final bool glow;
  const _TabGlyph(this.tab, this.ink, this.glow);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final path = Path();
    if (tab == AppTab.library) {
      for (final x in [2.0, 8.0]) {
        path
          ..addRect(Rect.fromLTWH(x, 3, 4.2, 18))
          ..moveTo(x, 6)
          ..relativeLineTo(4.2, 0);
      }
      path
        ..moveTo(14, 4)
        ..lineTo(18, 3)
        ..lineTo(22, 20)
        ..lineTo(18, 21)
        ..close()
        ..moveTo(17.4, 18)
        ..lineTo(21.3, 17);
    } else {
      for (final x in [3.5, 9.0, 15.0, 20.5]) {
        path.addOval(Rect.fromCenter(center: Offset(x, x < 5 || x > 19 ? 9 : 5), width: 3.6, height: 5.4));
      }
      path
        ..moveTo(6, 15)
        ..quadraticBezierTo(12, 5, 18, 15)
        ..cubicTo(23, 22, 17, 22.5, 12, 20)
        ..cubicTo(7, 22.5, 1, 22, 6, 15)
        ..close();
    }
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    if (glow) canvas.drawShadow(path, const Color(0xffffb349), 3, true);
    canvas.drawPath(path, pen);
  }

  @override
  bool shouldRepaint(_TabGlyph old) => tab != old.tab || ink != old.ink || glow != old.glow;
}

class SideNavigation extends StatelessWidget {
  final int selected;
  final bool wide;
  final ValueChanged<int> onSelect;
  final VoidCallback? onSearch;

  const SideNavigation({super.key, required this.selected, required this.wide, required this.onSelect, this.onSearch});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final seasonal = BookTheme.of(context) == BookTheme.seasons;
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    Color tint(AppTab page) => seasonal ? seasonTabColor(context, page.ornament) : colorScheme.primaryContainer;
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    final width = wide ? (isDesktop ? 212.0 : 160.0) : 76.0;
    final compact = lantern && wide && MediaQuery.sizeOf(context).height < 500;
    final padding = EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 8 : 18);
    final items = [
      if (!wide)
        Image.asset('assets/app_icon.png', width: 30, height: 30)
      else if (lantern)
        Padding(
          padding: EdgeInsets.only(left: 8, top: compact ? 2 : 10),
          child: const FractionallySizedBox(
            widthFactor: .70,
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Komga',
                style: TextStyle(fontFamily: 'Georgia', fontSize: 31, fontStyle: FontStyle.italic),
              ),
            ),
          ),
        )
      else
        const LandscapeBanner('Komga'),
      SizedBox(height: compact ? 10 : 24),
      if (wide)
        TextButton.icon(
          onPressed: onSearch ?? () => context.push(Routes.search),
          style: TextButton.styleFrom(
            backgroundColor: colorScheme.cardFill,
            side: BorderSide(color: lantern ? colorScheme.primary.withValues(alpha: .6) : colorScheme.cardEdge),
            foregroundColor: colorScheme.onSurfaceVariant,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            minimumSize: const Size.fromHeight(44),
          ),
          icon: const Icon(Icons.search_rounded, size: 20),
          label: Row(
            children: [
              const Expanded(child: Text('搜索图书')),
              if (isDesktop && (!lantern || !compact))
                Text(mac ? '⌘K' : 'Ctrl+K', style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        )
      else
        SearchButton(onSearch: onSearch),
      const SizedBox(height: 12),
      for (final page in AppTab.values) ...[
        if (page == AppTab.settings) Divider(height: compact ? 16 : 32),
        Tooltip(
          message: !isDesktop ? page.title : '${page.title}  ${mac ? "⌘" : "Ctrl+"}${page.index + 1}',
          child: wide
              ? CustomPaint(
                  foregroundPainter: seasonal && page.index == selected ? tabAccent(context, page.ornament) : null,
                  child: _tile(
                    context,
                    page,
                    lantern,
                    ListTile(
                      minTileHeight: compact ? 48 : null,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      selected: page.index == selected,
                      iconColor: lantern ? colorScheme.onSurface : null,
                      selectedTileColor: lantern ? Colors.transparent : tint(page).withValues(alpha: .82),
                      leading: page.glyph(context, page.index == selected),
                      title: Text(page.title),
                      onTap: () => onSelect(page.index),
                    ),
                  ),
                )
              : IconButton.filledTonal(
                  isSelected: page.index == selected,
                  style: page.index == selected
                      ? (lantern
                            ? IconButton.styleFrom(
                                backgroundColor: tint(page),
                                side: BorderSide(color: colorScheme.primary),
                              )
                            : seasonal
                            ? IconButton.styleFrom(backgroundColor: tint(page))
                            : null)
                      : IconButton.styleFrom(backgroundColor: Colors.transparent),
                  icon: page.glyph(context, page.index == selected),
                  onPressed: () => onSelect(page.index),
                ),
        ),
        SizedBox(height: compact ? 3 : 6),
      ],
    ];
    if (lantern && wide) {
      return SizedBox(
        width: width,
        child: SafeArea(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CustomPaint(
              painter: LanternSidebar(colorScheme.brightness == Brightness.dark),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: padding,
                    sliver: SliverList.list(children: items),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: SizedBox(height: 0, child: LanternPerch(selected: selected)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return SidebarSurface(
      width: width,
      child: SafeArea(
        child: ListView(padding: padding, children: items),
      ),
    );
  }

  Widget _tile(BuildContext context, AppTab page, bool lantern, Widget child) {
    if (!lantern || page.index != selected) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 320),
      child: Material(type: MaterialType.transparency, child: child),
      builder: (context, t, tile) => CustomPaint(
        painter: tabAccent(context, page.ornament, arrival: t),
        child: tile,
      ),
    );
  }
}

class SidebarSurface extends StatelessWidget {
  final double width;
  final Widget child;
  final bool inset;

  const SidebarSurface({super.key, required this.width, required this.child, this.inset = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: GlassSurface(
        tone: GlassTone.bar,
        radius: inset ? 20 : 0,
        child: CustomPaint(painter: sidebarDecoration(context), child: child),
      ),
    );
  }
}

class SearchButton extends StatelessWidget {
  final VoidCallback? onSearch;
  const SearchButton({super.key, this.onSearch});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: '搜索图书和系列',
    onPressed: onSearch ?? () => context.push(Routes.search),
    icon: const Icon(Icons.search_rounded),
  );
}
