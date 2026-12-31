import 'package:equatable/equatable.dart';

final RegExp _storedCombinedPattern = RegExp(r'^(\d+)-(\d+)/(\d+)(?:@(t|w)(\d+))?$');

/// @author illusion
/// @createdOn 2025/11/19
class EpubReaderIndex extends Equatable {
  /// 无 `i/n` 后缀（老数据仅 chapter）时 [page]、[totalPage] 均为本常量。
  static const int noStoredPagination = -1;

  final int chapter;
  final int page;
  final int totalPage;

  // 提取正文与网页 DOM 的字符计数不同，只有同模式才能复用偏移。
  final int? textOffset;
  final int? webOffset;

  const EpubReaderIndex({
    required this.chapter,
    required this.page,
    required this.totalPage,
    this.textOffset,
    this.webOffset,
  });

  /// 分页后可带 @t 或 @w 和章内字符偏移。
  factory EpubReaderIndex.fromStored(String stored) =>
      tryFromStored(stored) ?? const EpubReaderIndex(chapter: 0, page: noStoredPagination, totalPage: noStoredPagination);

  static EpubReaderIndex? tryFromStored(String stored) {
    final m = _storedCombinedPattern.firstMatch(stored);
    if (m != null) {
      return EpubReaderIndex(
        chapter: int.parse(m.group(1)!),
        page: int.parse(m.group(2)!),
        totalPage: int.parse(m.group(3)!),
        textOffset: m.group(4) == 't' ? int.parse(m.group(5)!) : null,
        webOffset: m.group(4) == 'w' ? int.parse(m.group(5)!) : null,
      );
    }
    final chapter = int.tryParse(stored);
    if (chapter == null || chapter < 0) return null;
    return EpubReaderIndex(
      chapter: chapter,
      page: noStoredPagination,
      totalPage: noStoredPagination,
    );
  }

  /// [totalPage] > 0 时写入 `chapter-page/totalPage`，否则仅写入十进制 [chapter]。
  static String encodeStored(int chapter, int page, int totalPage) {
    if (totalPage > 0) {
      return '$chapter-$page/$totalPage';
    }
    return '$chapter';
  }

  // 用原页中心定位，避免两种分页来回换算时不断向章首偏移。
  int pageFor(int total) => totalPage > 0 ? (2 * page + 1) * total ~/ (2 * totalPage) : 0;

  String toStoredString() {
    final position = encodeStored(chapter, page, totalPage);
    if (textOffset != null) return '$position@t$textOffset';
    if (webOffset != null) return '$position@w$webOffset';
    return position;
  }

  @override
  List<Object?> get props => [chapter, page, totalPage, textOffset, webOffset];
}
