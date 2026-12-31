import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komga_reader/main.dart' as app;

void main(List<String> args) {
  enableFlutterDriverExtension(enableTextEntryEmulation: false, handler: _desktopInput);
  app.main(args);
}

// Driver 的 scroll 发送触摸拖动，桌面阅读还需要键盘、滚轮和鼠标选区。
Future<String> _desktopInput(String? message) async {
  final binding = WidgetsBinding.instance;
  final controller = LiveWidgetController(binding);
  switch (message?.split(' ')) {
    case ['key', final name]:
      final key = LogicalKeyboardKey.knownLogicalKeys.firstWhere((k) => k.keyLabel.replaceAll(' ', '') == name);
      return (await controller.sendKeyEvent(key)).toString();
    case ['wheel', final x, final y, final dy]:
      binding.handlePointerEvent(
        PointerScrollEvent(
          position: Offset(double.parse(x), double.parse(y)),
          scrollDelta: Offset(0, double.parse(dy)),
        ),
      );
    case ['drag', final x, final y, final dx, final dy]:
      await controller.dragFrom(
        Offset(double.parse(x), double.parse(y)),
        Offset(double.parse(dx), double.parse(dy)),
        kind: PointerDeviceKind.mouse,
      );
    case ['focus']:
      final focus = FocusManager.instance.primaryFocus;
      return focus?.debugLabel ?? focus?.context?.widget.toStringShort() ?? 'none';
    default:
      throw ArgumentError.value(message);
  }
  return 'ok';
}
