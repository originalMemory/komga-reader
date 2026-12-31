import 'dart:math';

import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/read/models/novel_read_config.dart';
import 'package:material_ui/material_ui.dart';

/// 大屏两种渲染方式共用书页边界。
class BookLayout {
  static const bottomStatusBarHeight = 40.0;
  // 所有书框共用正文和页脚安全区，切换外观不重新分页。
  static const sideInset = 54.0;
  static const footerInset = 68.0;
  static const footerBottom = 38.0;
  static const footerHeight = 26.0;
  static const ribbonInset = 76.0;

  final Size screen;
  final EpubWebStyle style;
  const BookLayout(this.screen, this.style);

  static BookLayout? forScreen(Size size, EpubWebStyle style) => isLargeScreen(size) ? BookLayout(size, style) : null;

  double get width => screen.width;

  double get available => width - 2 * style.marginSide;
  bool get spread => available >= 900 && (isDesktop || width > screen.height);
  int get gap {
    if (!spread) return 0;
    // 书脊两侧各保留 20，滑杆只缩放其余留白，窄双栏下也能调节。
    final base = width - 2 * const EpubWebStyle().marginSide;
    return 40 + (max(24.0, base * .039 - 40) * style.columnGapPercent / 100).round();
  }

  EdgeInsets padding({bool web = false, double top = 0}) {
    // 网页单栏的 CSS 已在视口内侧留出 max(18px, 5.2vw)。
    final side = style.marginSide + sideInset - (web && !spread ? 18 : 0);
    return EdgeInsets.fromLTRB(side, style.marginTop + top + 54, side, style.marginBottom + footerBottom + footerHeight + 6);
  }
}
