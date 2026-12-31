import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/router/app_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/browse/views/komga_thumb_view.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/ui/loading_view.dart';

class RecordCover extends StatelessWidget {
  final String bookId;
  final String? heroTag;
  final double radius;

  const RecordCover(this.bookId, {super.key, this.heroTag, this.radius = 7});

  static Future<void> openBook(BuildContext context, String bookId, String heroTag) async {
    SmartDialog.showLoading(msg: '正在打开图书');
    try {
      final book = await KomgaRepo().getBook(bookId).onError<DioException>((error, _) async {
        final local = await BookAgent.instance.getLocalBook(bookId);
        if (local == null) throw error;
        return local;
      }, test: (error) => error.response == null);
      if (!context.mounted) return;
      context.push(Routes.book, extra: BookPageExtra(book: book, heroTag: heroTag));
    } catch (_) {
      SmartDialog.showNotify(msg: '打开图书失败', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      key: ValueKey(bookId),
      future: BookAgent.instance.getCoverPath(bookId),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: LoadingBooks());
        final path = snapshot.data;
        final cover = path == null || path == GlobalConstant.defaultThumbnailUrl
            ? const DefaultCover()
            : Image.file(File(path), fit: BoxFit.cover, errorBuilder: (_, _, _) => const DefaultCover());
        if (heroTag == null) return cover;
        return CoverHero(tag: heroTag!, coverId: bookId, corners: BorderRadius.circular(radius), image: cover);
      },
    );
  }
}
