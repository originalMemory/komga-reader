import 'package:komga_reader/common/ui/landscape.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/platform_value.dart';

/// 信息行组件工具类
class KomgaInfoRow {
  static Widget buildTagsRow(String label, List<String> tags, ColorScheme colors) {
    return _row(
      label,
      colors,
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final tag in tags)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: colors.cardFill, borderRadius: BorderRadius.circular(8)),
              child: Text(tag, style: platformTextStyle(fontSize: 12, color: colors.primary)),
            ),
        ],
      ),
    );
  }

  static Widget buildLabelRow(String label, String value, ColorScheme colors) {
    return _row(
      label,
      colors,
      Text(value, style: platformTextStyle(fontSize: 14, height: 1.55, color: colors.onSurface)),
    );
  }

  static Widget _row(String label, ColorScheme colors, Widget content) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(label, style: platformTextStyle(fontSize: 13, height: 1.65, color: colors.onSurfaceVariant)),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }
}
