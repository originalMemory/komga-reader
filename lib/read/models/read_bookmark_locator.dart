import 'dart:math';
import 'dart:ui' show TextRange;

// 三端按去掉空白后的 UTF-16 偏移定位，图片占一个对象替换字符。
class BookmarkText {
  static final _space = RegExp(r'\s+');
  final String source;
  late final String text = source.replaceAll(_space, '');
  late final _runs = RegExp(r'\S+').allMatches(source).toList();

  BookmarkText(this.source);

  Map<String, dynamic> locator(int offset, String content) {
    final start = source.substring(0, offset).replaceAll(_space, '').length;
    final end = start + content.replaceAll(_space, '').length;
    return {
      'start': start,
      'prefix': text.substring(max(0, start - 50), start),
      'suffix': text.substring(end, min(text.length, end + 50)),
    };
  }

  // 搜索边界必须唯一，不能像普通书签一样在上下文不符时只按原句定位。
  int? locateBoundary(Map<String, dynamic> locator) {
    final prefix = locator['prefix'] as String;
    final suffix = locator['suffix'] as String;
    if (prefix.isEmpty || suffix.isEmpty) return null;
    final context = prefix + suffix;
    final match = text.indexOf(context);
    if (match < 0 || text.indexOf(context, match + 1) >= 0) return null;
    return _range(match + prefix.length, 1)?.start;
  }

  TextRange? locate(String content, Map<String, dynamic> locator) {
    final exact = content.replaceAll(_space, '');
    if (exact.isEmpty) return null;
    final offset = locator['start'];
    int start;
    if (offset is int && offset >= 0 && offset <= text.length && text.startsWith(exact, offset)) {
      start = offset;
    } else {
      final prefix = locator['prefix'] as String;
      final context = '$prefix$exact${locator['suffix']}';
      final match = text.indexOf(context);
      if (match >= 0 && text.indexOf(context, match + 1) == -1) {
        start = match + prefix.length;
      } else {
        start = text.indexOf(exact);
        if (start < 0 || text.indexOf(exact, start + 1) != -1) return null;
      }
    }
    return _range(start, exact.length);
  }

  TextRange? _range(int start, int length) {
    var cursor = 0;
    int? from;
    for (final run in _runs) {
      final next = cursor + run.end - run.start;
      if (start < next) from ??= run.start + start - cursor;
      if (start + length <= next) {
        return TextRange(start: from!, end: run.start + start + length - cursor);
      }
      cursor = next;
    }
    return null;
  }
}
