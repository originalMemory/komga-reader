import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komga_reader/common/ui/app_lifecycle.dart';

void main() {
  testWidgets('桌面失焦或隐藏只暂停一次，恢复焦点后继续；手机仍在 paused 暂停', (tester) async {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
      debugDefaultTargetPlatformOverride = platform;
      final key = GlobalKey<_LifecycleProbeState>();
      await tester.pumpWidget(_LifecycleProbe(key: key));
      final state = key.currentState!;

      state.didChangeAppLifecycleState(AppLifecycleState.inactive);
      expect(state.pauses, platform == TargetPlatform.windows ? 1 : 0);
      state.didChangeAppLifecycleState(AppLifecycleState.hidden);
      state.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(state.pauses, 1);
      expect(state.isResumed, isFalse);

      state.didChangeAppLifecycleState(AppLifecycleState.hidden);
      state.didChangeAppLifecycleState(AppLifecycleState.inactive);
      expect(state.pauses, 1);
      state.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(state.resumes, 1);
      expect(state.isResumed, isTrue);

      if (platform == TargetPlatform.windows) {
        state.didChangeAppLifecycleState(AppLifecycleState.hidden);
        expect(state.pauses, 2);
        state.didChangeAppLifecycleState(AppLifecycleState.resumed);
        expect(state.resumes, 2);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
    debugDefaultTargetPlatformOverride = null;
  });
}

class _LifecycleProbe extends StatefulWidget {
  const _LifecycleProbe({super.key});

  @override
  State<_LifecycleProbe> createState() => _LifecycleProbeState();
}

class _LifecycleProbeState extends State<_LifecycleProbe>
    with WidgetsBindingObserver, AppLifecycle {
  int pauses = 0;
  int resumes = 0;

  @override
  void onAppPaused() {
    super.onAppPaused();
    pauses++;
  }

  @override
  void onAppResumed() {
    super.onAppResumed();
    resumes++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
