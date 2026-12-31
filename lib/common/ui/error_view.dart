import 'package:flutter_smart_dialog/flutter_smart_dialog.dart' show NotifyType;
import 'package:komga_reader/common/ui/landscape.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';

class CommonErrorView extends StatelessWidget {
  final VoidCallback onTap;

  final String message;

  const CommonErrorView({super.key, required this.onTap, this.message = '内容加载失败'});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: UiMotion.of(context, const Duration(milliseconds: 660)),
            builder: (context, t, child) =>
                Transform.rotate(angle: math.sin(t * 5 * math.pi) * (1 - t) * .26, child: child),
            child: Stack(
              children: [
                Icon(Icons.auto_stories_rounded, size: 64, color: colors.primary),
                Positioned(bottom: 0, right: 0, child: Icon(Icons.error_rounded, size: 24, color: colors.error)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: colors.onSurface, fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('重新加载'),
          ),
        ],
      ),
    );
  }
}

class ActionNotice extends StatelessWidget {
  final String message;
  final NotifyType? type;

  const ActionNotice(this.message, {super.key, this.type});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, ink, ornament) = switch (type) {
      NotifyType.success => (Icons.check_circle_rounded, colors.primary, Ornament.success),
      NotifyType.warning => (Icons.warning_amber_rounded, colors.secondary, Ornament.warning),
      NotifyType.error || NotifyType.failure => (Icons.error_rounded, colors.error, Ornament.failure),
      _ => (Icons.info_outline_rounded, colors.primary, Ornament.info),
    };
    final toast = type == null;
    final split = message.indexOf('\n');
    return SafeArea(
      minimum: const EdgeInsets.all(16),
      child: Align(
        alignment: toast ? Alignment.bottomCenter : Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: 12, bottom: toast ? 80 : 0),
          child: Semantics(
            liveRegion: true,
            child: GlassSurface(
              tone: GlassTone.overlay,
              radius: toast ? 24 : 18,
              child: CustomPaint(
                painter: cardAccent(context, ornament),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 28, 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: split < 0 ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: ink, size: 22),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              text: split < 0 ? message : message.substring(0, split),
                              children: [
                                if (split >= 0)
                                  TextSpan(
                                    text: message.substring(split),
                                    style: TextStyle(color: colors.onSurfaceVariant, fontWeight: FontWeight.normal),
                                  ),
                              ],
                            ),
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 14,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
