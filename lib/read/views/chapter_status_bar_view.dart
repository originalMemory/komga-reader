import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/extension/double_extension.dart';
import 'package:komga_reader/read/models/epub_chapter_format_vo.dart';
import 'package:komga_reader/read/utils/book_layout.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart';

class ChapterStatusBarView extends StatelessWidget {
  final ChapterStatusBarVo vo;
  final String bookTitle;
  final BookLayout? layout;
  final VoidCallback onOpenContents;
  final ({VoidCallback back, VoidCallback dismiss})? returnActions;
  final VoidCallback? onJumpToBody;

  const ChapterStatusBarView({
    super.key,
    required this.vo,
    required this.bookTitle,
    required this.layout,
    required this.onOpenContents,
    this.returnActions,
    this.onJumpToBody,
  });

  @override
  Widget build(BuildContext context) {
    final bookLayout = layout != null;
    final inset = bookLayout ? BookLayout.footerInset : MediaQuery.sizeOf(context).width * .042;
    return Positioned(
      left: inset,
      right: inset,
      bottom: bookLayout ? BookLayout.footerBottom : 0,
      height: bookLayout ? BookLayout.footerHeight : BookLayout.bottomStatusBarHeight,
      child: SelectionContainer.disabled(
        child: ReaderStatusBar.chapter(
          spread: layout?.spread ?? false,
          returnActions: returnActions,
          onJumpToBody: onJumpToBody,
          title: vo.title.isEmpty ? bookTitle : vo.title,
          onOpenContents: onOpenContents,
          page: vo.totalPage > 0 ? '${vo.page + 1} / ${vo.totalPage}' : '…',
          progress: Text(vo.progress.toPercentString()),
        ),
      ),
    );
  }
}
