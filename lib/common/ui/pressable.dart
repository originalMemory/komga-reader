import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:material_ui/material_ui.dart';

/// @author illusion
/// @createdOn 2021/03/14

class Pressable extends StatefulWidget {
  final Function() onTap;
  final Function()? onLongPress;
  final BorderRadius borderRadius;
  final Widget child;

  const Pressable({super.key, required this.child, required this.onTap, this.onLongPress, required this.borderRadius});

  @override
  State<StatefulWidget> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  bool _down = false;
  late final _press = AnimationController(vsync: this);

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _press.duration = UiMotion.of(context, UiMotion.press);
    _press.reverseDuration = UiMotion.of(context, UiMotion.quick);
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      onTapDown: (_) {
        _down = true;
        _press.forward().then((_) {
          if (!_down && mounted) _press.reverse();
        });
      },
      onTapUp: (_) {
        _down = false;
        if (_press.isCompleted) _press.reverse();
      },
      onTapCancel: () {
        _down = false;
        _press.reverse();
      },
      child: AnimatedBuilder(
        animation: _press,
        child: widget.child,
        builder: (_, child) => DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            color: Colors.black.withValues(alpha: .09 * _press.value),
          ),
          child: child,
        ),
      ),
    );
  }
}
