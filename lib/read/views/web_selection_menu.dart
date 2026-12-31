import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/views/reader_selection_menu.dart';
import 'package:komga_reader/read/views/epub_link.dart';

class WebSelectionMenu {
  final _menu = ContextMenuController();
  bool active = false;
  bool get isShown => _menu.isShown;
  late InAppWebViewController _controller;

  void bind(
    BuildContext context,
    InAppWebViewController controller,
    EpubReaderBaseCubit reader,
    EdgeInsets Function() padding,
    EpubJump jump,
  ) {
    _controller = controller;
    controller.addJavaScriptHandler(
      handlerName: 'selection',
      callback: (args) {
        active = args.first as bool;
        if (!active) _menu.remove();
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'readerMenu',
      callback: (args) {
        if (!context.mounted) return;
        final data = args.first as Map;
        final mark = reader.chapterMarks(reader.curIndex.chapter).firstWhereOrNull((m) => m.uuid == data['uuid']);
        final box = context.findRenderObject() as RenderBox;
        final inset = padding();
        final x = inset.left + (data['x'] as num);
        Offset point(num y) => box.localToGlobal(Offset(x, inset.top + y));
        final anchors = TextSelectionToolbarAnchors(
          primaryAnchor: point(data['top']),
          secondaryAnchor: point(data['bottom']),
        );
        final copyText = data['copyText'] as String?;
        final searchStart = (data['searchStart'] as Map?)?.cast<String, dynamic>();
        String? searchQuery() => data['baseText'] as String?;
        if (data['whole'] == true) {
          if (mark != null) {
            showHighlightMenu(
              context: context,
              menu: _menu,
              reader: reader,
              jump: jump,
              mark: mark,
              searchStart: searchStart,
              copyText: copyText,
              searchQuery: searchQuery,
              anchors: anchors,
            );
          }
          return;
        }
        _menu.show(
          context: context,
          contextMenuBuilder: (_) => readerSelectionMenu(
            context: context,
            reader: reader,
            jump: jump,
            content: data['plain'] as String,
            searchStart: searchStart,
            copyText: copyText,
            searchQuery: searchQuery,
            anchors: anchors,
            containsImage: data['containsImage'] as bool,
            highlight: mark,
            clear: clear,
            onHighlight: () async {
              final chapter = reader.curIndex.chapter;
              final value = await controller.evaluateJavascript(source: 'JSON.stringify(window.takeReaderHighlight())');
              if (!context.mounted || chapter != reader.curIndex.chapter || value == null) return;
              final selection = jsonDecode(value as String);
              if (selection != null) {
                await reader.addBookMark(selection['content'], locator: selection['locator']);
              }
            },
          ),
        );
      },
    );
  }

  bool dismissHighlight() {
    if (!_menu.isShown || active) return false;
    _menu.remove();
    return true;
  }

  void clear() {
    _menu.remove();
    if (!active) return;
    active = false;
    _controller.evaluateJavascript(source: 'window.getSelection().removeAllRanges()');
  }

  void dispose() => _menu.remove();
}
