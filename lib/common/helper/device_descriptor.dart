import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

final Future<String?> readingDeviceDescriptor = _buildDeviceDescriptor();

Future<String?> _buildDeviceDescriptor() async {
  if (kIsWeb) {
    return 'web/unknown';
  }
  final plugin = DeviceInfoPlugin();
  try {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final a = await plugin.androidInfo;
        final name = '${a.manufacturer} ${a.model}'.trim();
        return name.isEmpty ? 'android/unknown' : 'android/$name';
      case TargetPlatform.iOS:
        final i = await plugin.iosInfo;
        final name = i.modelName.isNotEmpty ? i.modelName : i.utsname.machine;
        return 'ios/$name';
      case TargetPlatform.macOS:
        final m = await plugin.macOsInfo;
        return 'macos/${m.computerName}';
      case TargetPlatform.windows:
        final w = await plugin.windowsInfo;
        return 'windows/${w.computerName}';
      case TargetPlatform.linux:
        final l = await plugin.linuxInfo;
        return 'linux/${l.prettyName}';
      case TargetPlatform.fuchsia:
        return 'fuchsia/unknown';
    }
  } catch (_) {
    return null;
  }
}
