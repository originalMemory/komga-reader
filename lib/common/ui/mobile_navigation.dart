import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/side_navigation.dart';

import 'book_theme.dart';

import 'package:komga_reader/common/platform_value.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/ui/landscape.dart';

class MobileScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MobileScaffold({super.key, required this.navigationShell});

  static const _barHeight = 64.0;
  static const _barInsets = EdgeInsets.fromLTRB(14, 6, 14, 8);
  static const _tabs = AppTab.values;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scene = _tabs[navigationShell.currentIndex].ornament;
    if (isTablet(size)) {
      return NavigationBackdrop(
        scene: scene,
        child: Scaffold(
          body: Row(
            children: [
              SideNavigation(wide: size.width >= 900, selected: navigationShell.currentIndex, onSelect: _select),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }
    return NavigationBackdrop(
      scene: scene,
      bottomInset: _barHeight + _barInsets.top + max(_barInsets.bottom, MediaQuery.paddingOf(context).bottom),
      child: Scaffold(body: navigationShell, bottomNavigationBar: _navigationBar(context)),
    );
  }

  void _select(int index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);

  Widget _navigationBar(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final index = navigationShell.currentIndex;
    final tab = _tabs[index].ornament;
    final seasonal = BookTheme.of(context) == BookTheme.seasons;
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    final plain = BookTheme.of(context) == BookTheme.plain;
    final tint = seasonal ? seasonTabColor(context, tab) : colors.primaryContainer;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      minimum: _barInsets,
      child: Center(
        heightFactor: 1,
        child: Container(
          height: _barHeight,
          constraints: const BoxConstraints(maxWidth: 500),
          child: GlassSurface(
            tone: GlassTone.navigation,
            ornament: seasonal ? tab : null,
            radius: 32,
            padding: const EdgeInsets.all(5),
            child: Stack(
              children: [
                if (lantern)
                  Positioned.fill(
                    child: LanternTrack(
                      index: index,
                      tab: tab,
                      duration: reduced ? Duration.zero : const Duration(milliseconds: 320),
                    ),
                  )
                else
                  Positioned.fill(
                    child: AnimatedAlign(
                      duration: reduced ? Duration.zero : const Duration(milliseconds: 320),
                      curve: const Cubic(.22, .85, .25, 1.05),
                      alignment: AlignmentDirectional(2 * index / (_tabs.length - 1) - 1, 0),
                      child: FractionallySizedBox(
                        widthFactor: 1 / _tabs.length,
                        heightFactor: 1,
                        child: AnimatedContainer(
                          duration: seasonal && !reduced ? const Duration(milliseconds: 320) : Duration.zero,
                          curve: Curves.easeOutCubic,
                          decoration: ShapeDecoration(
                            shape: StadiumBorder(side: BorderSide(color: colors.primary.withValues(alpha: .26), width: .8)),
                            color: plain ? tint : null,
                            gradient: plain ? null : LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color.lerp(tint, colors.primary, seasonal ? .06 : .19)!, tint],
                            ),
                            shadows: plain ? null : [BoxShadow(color: colors.primary.withValues(alpha: .12), blurRadius: 6)],
                          ),
                          child: seasonal
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(32),
                                  child: TweenAnimationBuilder<double>(
                                    key: ValueKey(tab),
                                    tween: Tween(begin: reduced ? 1 : 0, end: 1),
                                    duration: const Duration(milliseconds: 330),
                                    curve: Curves.easeOutCubic,
                                    child: CustomPaint(painter: tabAccent(context, tab)),
                                    builder: (_, t, child) => Transform.scale(
                                      scale: .65 + t * .35,
                                      alignment: Alignment.centerRight,
                                      child: Opacity(opacity: t, child: child),
                                    ),
                                  ),
                                )
                              : RepaintBoundary(child: CustomPaint(painter: tabAccent(context, tab))),
                        ),
                      ),
                    ),
                  ),
                Row(children: [for (int i = 0; i < _tabs.length; i++) Expanded(child: _tab(context, i, reduced))]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int index, bool reduced) {
    final colors = Theme.of(context).colorScheme;
    final selected = index == navigationShell.currentIndex;
    final tab = _tabs[index];
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => _select(index),
        child: TweenAnimationBuilder<double>(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 230),
          curve: Curves.easeOutCubic,
          tween: Tween(end: selected ? 1.0 : 0.0),
          builder: (context, t, _) {
            final color = Color.lerp(colors.onSurfaceVariant, colors.onPrimaryContainer, t);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Transform.scale(
                  scale: 1 + .12 * t,
                  child: tab.glyph(context, t >= .5, size: 22, color: color),
                ),
                const SizedBox(height: 3),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tab.title,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.2,
                        color: color,
                        fontWeight: FontWeight.lerp(FontWeight.w500, FontWeight.w700, t),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class TabPages extends StatefulWidget {
  final int index;
  final List<Widget> children;
  const TabPages({super.key, required this.index, required this.children});

  @override
  State<TabPages> createState() => _TabPagesState();
}

class _TabPagesState extends State<TabPages> {
  int? _previous;

  @override
  void didUpdateWidget(TabPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _previous = oldWidget.index;
    }
  }

  @override
  Widget build(BuildContext context) {
    final previous = _previous;
    final direction = (widget.index - (previous ?? widget.index)).sign;
    const tabs = AppTab.values;
    // 搜索是桌面的独立入口，只有四个一级页参与换景。
    final duration =
        previous == null || previous >= tabs.length || widget.index >= tabs.length || MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : homeTransitionDuration(BookTheme.of(context), tabs[previous].ornament, tabs[widget.index].ornament);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final (i, page) in widget.children.indexed)
          TweenAnimationBuilder<double>(
            tween: Tween(end: i == widget.index ? 1.0 : 0.0),
            duration: duration * (i == widget.index ? .56 : .24),
            curve: i == widget.index ? const Interval(.41, 1, curve: Curves.easeInOutCubic) : Curves.easeInQuad,
            child: ExcludeFocus(
              excluding: i != widget.index,
              child: TickerMode(enabled: i == widget.index, child: page),
            ),
            builder: (context, value, child) {
              final active = i == widget.index;
              return Offstage(
                offstage: value == 0,
                child: IgnorePointer(
                  ignoring: !active,
                  child: ExcludeSemantics(
                    excluding: !active,
                    child: Transform.translate(
                      offset: Offset((active ? 12 : -6) * direction * (1 - value), 0),
                      child: Opacity(opacity: value, child: child),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
