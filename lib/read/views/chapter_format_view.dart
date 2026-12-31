import 'dart:math';

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/rendering.dart'
    show
        BoxHitTestResult,
        RenderMetaData,
        RenderParagraph,
        SelectionStatus,
        SelectionResult,
        SelectionEdgeUpdateEvent,
        SelectionEventType;
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/extension/widget_extension.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/read/cubits/epub_reader_format_cubit.dart';
import 'package:komga_reader/read/models/epub_chapter_format_vo.dart';
import 'package:komga_reader/read/models/html_content.dart';
import 'package:komga_reader/read/utils/book_layout.dart';
import 'package:komga_reader/read/utils/chapter_layout.dart';
import 'package:komga_reader/read/views/bookmark_ribbon.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart' show paperSettings;
import 'package:komga_reader/read/views/epub_link.dart';
import 'package:komga_reader/read/views/flip/reader_flip_gesture.dart';
import 'package:komga_reader/read/views/reader_selection_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';
import 'package:komga_reader/read/views/epub_media.dart';

part 'chapter_page_body.dart';
part 'chapter_selection.dart';

class ChapterFormatView extends StatelessWidget {
  final EpubChapterFormatVo vo;
  final ChapterLayout layout;

  final bool current;
  final VoidCallback? onShowOverlay;

  const ChapterFormatView({
    super.key,
    required this.vo,
    required this.layout,
    this.current = false,
    this.onShowOverlay,
  });

  @override
  Widget build(BuildContext context) {
    if (!current && !layout.spread) return _PageBody(vo, layout);
    return _PageSelection(
      key: ValueKey((vo.index, layout)),
      active: current,
      vo: vo,
      layout: layout,
      onShowOverlay: onShowOverlay,
    );
  }
}
