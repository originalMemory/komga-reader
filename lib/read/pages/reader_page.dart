import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/title_bar.dart' show WindowCaption;
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'epub_reader_page.dart';
import 'manga_reader_page.dart';

Widget readerPage(Object? extra) => switch (extra) {
  String path => _LocalBookStart(path),
  EpubReaderExtra() => EpubReaderPage.create(extra),
  MangaReaderExtra() => MangaReaderPage.create(extra),
  _ => throw StateError('缺少阅读参数'),
};

/// 文件关联冷启动直接在根页面解析原包，不创建首页或登录页。
class _LocalBookStart extends StatefulWidget {
  final String path;
  const _LocalBookStart(this.path);

  @override
  State<_LocalBookStart> createState() => _LocalBookStartState();
}

class _LocalBookStartState extends State<_LocalBookStart> {
  late var _book = _open();

  Future<Object> _open() async {
    final extra = await BookAgent.loadLocalBook(widget.path);
    if (!mounted && extra is MangaReaderExtra) extra.pages.close();
    return extra;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Object>(
    future: _book,
    builder: (context, snapshot) {
      if (snapshot.data case final extra?) return readerPage(extra);
      return WindowCaption.wrap(
        Scaffold(
          body: Center(
            child: snapshot.hasError
                ? CommonErrorView(
                    message: BookAgent.localBookError(widget.path, snapshot.error),
                    onTap: () => setState(() => _book = _open()),
                  )
                : const PageLoadingView(),
          ),
        ),
        bookTitle: p.basename(widget.path),
      );
    },
  );
}
