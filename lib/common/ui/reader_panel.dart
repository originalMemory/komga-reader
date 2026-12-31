import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/helper/screen_util.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/title_bar.dart';

class ReaderPanel extends StatefulWidget {
  final bool reading;
  final String title;
  final IconData icon;
  final Widget child;
  final Alignment alignment;
  final Widget? action;
  final VoidCallback? onClose;

  const ReaderPanel({
    super.key,
    this.reading = false,
    required this.title,
    required this.icon,
    required this.child,
    required this.alignment,
    this.action,
    this.onClose,
  });

  static Alignment get quickAlignment => isLargeScreen(ScreenUtil.screenSize) ? Alignment.center : Alignment.bottomCenter;

  // SmartDialog 的浮层属于主窗口。独立阅读时让侧栏与阅读器共用 Navigator。
  static Future<T?> show<T>(BuildContext context, {required Alignment alignment, required WidgetBuilder builder}) {
    final duration = UiMotion.of(context, UiMotion.enter);
    Widget transition(Animation<double> animation, Widget child) {
      final motion = animation.drive(CurveTween(curve: Curves.easeOut));
      if (alignment == Alignment.center) {
        return FadeTransition(
          opacity: motion,
          child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(motion), child: child),
        );
      }
      return SlideTransition(
        position: Tween(begin: Offset(alignment.x, alignment.y), end: Offset.zero).animate(motion),
        child: child,
      );
    }

    if (!ReaderWindow.contains(context)) {
      return SmartDialog.show<T>(
        alignment: alignment,
        builder: builder,
        animationTime: duration,
        animationBuilder: (controller, child, _) {
          controller.reverseDuration = duration == Duration.zero ? Duration.zero : UiMotion.quick;
          return transition(controller, child);
        },
      );
    }
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭',
      transitionDuration: duration,
      pageBuilder: (context, _, _) => Material(type: MaterialType.transparency, child: builder(context)),
      transitionBuilder: (_, animation, _, child) => Align(alignment: alignment, child: transition(animation, child)),
    );
  }

  static Future<void> dismiss<T>(BuildContext context, [T? result]) async {
    if (ReaderWindow.contains(context)) {
      Navigator.pop(context, result);
    } else {
      await SmartDialog.dismiss<T>(status: SmartStatus.dialog, result: result);
    }
  }

  @override
  State<ReaderPanel> createState() => _ReaderPanelState();
}

class _ReaderPanelState extends State<ReaderPanel> with SingleTickerProviderStateMixin {
  AnimationController? _drag;

  @override
  void dispose() {
    _drag?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ReaderPanel(:alignment, :reading, :onClose, :title, :icon, :action, :child) = widget;
    final colors = Theme.of(context).colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final bottom = alignment == Alignment.bottomCenter;
    final side = alignment == Alignment.centerLeft || alignment == Alignment.centerRight;
    const corner = Radius.circular(26);
    final radius = switch (alignment) {
      Alignment.centerLeft => const BorderRadius.horizontal(right: corner),
      Alignment.centerRight => const BorderRadius.horizontal(left: corner),
      Alignment.bottomCenter => const BorderRadius.vertical(top: corner),
      _ => const BorderRadius.all(corner),
    };
    final close = onClose ?? () => ReaderPanel.dismiss(context);
    final drag = bottom ? (_drag ??= AnimationController(vsync: this)) : null;
    final settle = UiMotion.of(context, UiMotion.quick);
    void restore() => drag!.animateTo(0, curve: Curves.easeOutCubic, duration: settle);
    final panel = Container(
      width: switch (alignment) {
        Alignment.center => 392,
        Alignment.bottomCenter => screen.width,
        _ => (screen.width * .88).clamp(0.0, 424.0),
      },
      height: side ? screen.height : null,
      constraints: side ? null : BoxConstraints(maxHeight: screen.height * .75),
      child: ClipRRect(
        borderRadius: radius,
        child: BookBackdrop(
          panel: true,
          readerSide: side && (reading || BookTheme.of(context) == BookTheme.lantern) ? alignment : null,
          child: SafeArea(
            top: side,
            child: Column(
              mainAxisSize: side ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (drag != null)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: (_) => drag.stop(),
                    onVerticalDragUpdate: (details) => drag.value += details.delta.dy / context.size!.height,
                    onVerticalDragCancel: restore,
                    onVerticalDragEnd: (details) {
                      final speed = details.velocity.pixelsPerSecond.dy;
                      if (speed > 700 || (drag.value >= .3 && speed > -700)) {
                        close();
                      } else {
                        restore();
                      }
                    },
                    child: SizedBox(
                      height: 24,
                      width: double.infinity,
                      child: Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(color: colors.outlineVariant, borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    ),
                  ),
                PanelHeader(
                  title: title,
                  alignment: alignment,
                  icon: icon,
                  bottom: bottom,
                  action: action,
                  onClose: close,
                ),
                if (side) Expanded(child: child) else Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
    // 桌面侧栏的玻璃底也要避开窗口按钮。
    Widget content = side && WindowCaption.enabled ? SafeArea(bottom: false, child: panel) : panel;
    if (drag != null) {
      content = SlideTransition(
        position: drag.drive(Tween(begin: Offset.zero, end: const Offset(0, 1))),
        child: panel,
      );
    }
    // 使用路由展示的面板由路由自身处理 Esc 和系统返回。
    return onClose == null && !ReaderWindow.contains(context) ? withPanelEscape(content) : content;
  }
}

class ReaderPanelTabs extends StatelessWidget {
  final Map<String, Widget> tabs;
  final TabController? controller;

  const ReaderPanelTabs({super.key, required this.tabs, this.controller});

  @override
  Widget build(BuildContext context) {
    if (tabs.length == 1) return tabs.values.first;
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
          child: TabBar(
            controller: controller,
            indicator: BoxDecoration(color: colors.primaryContainer, borderRadius: radius),
            splashBorderRadius: radius,
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: colors.onPrimaryContainer,
            tabs: [for (final title in tabs.keys) Tab(height: 42, text: title)],
          ),
        ),
        const Divider(),
        Expanded(child: TabBarView(controller: controller, children: tabs.values.toList())),
      ],
    );
    return controller == null ? DefaultTabController(length: tabs.length, child: content) : content;
  }
}

Widget withPanelEscape(Widget child, {SmartStatus status = SmartStatus.dialog}) {
  if (!isDesktop) return child;
  return CallbackShortcuts(
    bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => SmartDialog.dismiss(status: status)},
    child: FocusScope(child: Focus(autofocus: true, child: child)),
  );
}

class PanelHeader extends StatelessWidget {
  final Alignment alignment;
  final String title;
  final IconData icon;
  final VoidCallback onClose;
  final Widget? action;
  final bool bottom;
  final bool destructive;

  const PanelHeader({
    super.key,
    this.alignment = Alignment.center,
    required this.title,
    required this.icon,
    required this.onClose,
    this.action,
    this.bottom = false,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    const style = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);
    final label = Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: style);
    return Stack(
      children: [
        if (!lantern) Positioned(
          right: 0,
          bottom: 0,
          left: 74,
          child: Align(
            alignment: Alignment.bottomRight,
            child: Opacity(
              opacity: action == null ? .40 : .22,
              child: ThemeMark(
                destructive ? Ornament.warning : bottom ? Ornament.info : Ornament.menu,
                size: action == null ? const Size(116, 28) : const Size(84, 20),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(18, bottom ? 0 : 10, 8, 10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: destructive ? colors.errorContainer : colors.primaryContainer,
                foregroundColor: destructive ? colors.onErrorContainer : colors.onPrimaryContainer,
                child: Icon(icon, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: !lantern ? label : LayoutBuilder(builder: (context, bounds) {
                  // 操作和关闭按钮已在 Row 中占位。只使用单行标题余下的空间。
                  final width = TextPainter.computeWidth(
                    text: TextSpan(text: title, style: DefaultTextStyle.of(context).style.merge(style)),
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  );
                  if (bounds.maxWidth - width < 78) return label;
                  final mark = switch (alignment) {
                    _ when destructive => Ornament.warning,
                    Alignment.centerLeft => Ornament.menu,
                    Alignment.centerRight => Ornament.appearance,
                    Alignment.bottomCenter => Ornament.bookmark,
                    _ => Ornament.info,
                  };
                  return Row(children: [
                    Expanded(child: label),
                    IgnorePointer(child: Transform.translate(
                      offset: const Offset(0, 13),
                      child: ThemeMark(mark, size: const Size(68, 26)),
                    )),
                  ]);
                }),
              ),
              ?action,
              IconButton(tooltip: '关闭', icon: const Icon(Icons.close_rounded), onPressed: onClose),
            ],
          ),
        ),
      ],
    );
  }
}

class BookDialog extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final List<Widget> actions;
  final bool destructive;
  final VoidCallback? onClose;
  final double width;

  static Future<T?> show<T>({required BuildContext context, required WidgetBuilder builder}) {
    return showDialog<T>(
      context: context,
      builder: builder,
      animationStyle: UiMotion.dialog(context),
    );
  }

  const BookDialog({
    this.width = 392,
    this.onClose,
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.actions = const [],
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: GlassSurface(
        tone: GlassTone.overlay,
        ornament: destructive ? Ornament.warning : Ornament.info,
        radius: 24,
        child: SizedBox(
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PanelHeader(
                title: title,
                icon: icon,
                destructive: destructive,
                onClose: onClose ?? () => Navigator.pop(context),
              ),
              const Divider(height: 1),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: colors.onSurfaceVariant, fontSize: 15, height: 1.65),
                    child: child,
                  ),
                ),
              ),
              if (actions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: OverflowBar(
                    alignment: MainAxisAlignment.end,
                    spacing: 10,
                    overflowSpacing: 6,
                    children: actions,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget? readerWindowSettings() {
  if (!WindowCaption.enabled || ReaderWindow.open || ReaderWindow.enabled) return null;
  final prefs = GlobalConstant.instance;
  return PanelGroup(
    '窗口',
    ornament: Ornament.windowBar,
    children: [
      StatefulBuilder(
        builder: (_, setState) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('记住阅读窗口最大化状态'),
          subtitle: Text(prefs.rememberReaderMaximized ? 'EPUB 和漫画共用，退出阅读后恢复原窗口状态' : '阅读和浏览共用窗口状态，退出时保持不变'),
          value: prefs.rememberReaderMaximized,
          onChanged: (value) {
            WindowCaption.setRememberMaximized(value);
            setState(() {});
          },
        ),
      ),
    ],
  );
}

class PanelGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  final Ornament? ornament;
  const PanelGroup(this.title, {super.key, required this.children, this.trailing, this.ornament});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: colors.cardFill,
        shape: colors.cardShape(18),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: colors.primary),
                    ),
                  ),
                  if (trailing != null)
                    trailing!
                  else if (ornament != null)
                    Opacity(opacity: .72, child: ThemeMark(ornament!, size: const Size(64, 21))),
                ],
              ),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class PanelOptions<T extends Object> extends StatelessWidget {
  final Map<T, String> labels;
  final T value;
  final ValueChanged<T> onChanged;
  const PanelOptions({super.key, required this.labels, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.onSurface.withValues(alpha: .05), borderRadius: BorderRadius.circular(13)),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final entry in labels.entries)
              Expanded(
                child: Semantics(
                  selected: entry.key == value,
                  child: Material(
                    borderRadius: BorderRadius.circular(11),
                    color: Colors.transparent,
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        gradient: entry.key == value ? jadeGradient(colors) : null,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: () => onChanged(entry.key),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Text(
                            entry.value,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: entry.key == value ? colors.onPrimary : colors.onSurfaceVariant,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
