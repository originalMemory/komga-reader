import 'package:flutter/widgets.dart';

/// @author wuhb
/// @createdOn 2022/6/24
class ScreenUtil {
  static double _screenWidth = 0.0;
  static double _screenHeight = 0.0;
  static double _contentHeight = 0.0;
  static double _topPadding = 0.0;
  static double _bottomPadding = 0.0;
  static double _devicePixelRatio = 1.0;

  static void init(BuildContext context) {
    final query = MediaQuery.of(context);
    _screenWidth = query.size.width;
    _screenHeight = query.size.height;
    _contentHeight = _screenHeight - query.padding.top;
    _topPadding = query.padding.top;
    _bottomPadding = query.padding.bottom;
    _devicePixelRatio = query.devicePixelRatio;
  }

  static double get screenWidth => _screenWidth;

  static double get screenHeight => _screenHeight;

  static double get contentHeight => _contentHeight;

  static double get topPadding => _topPadding;

  static double get bottomPadding => _bottomPadding;

  static double get devicePixelRatio => _devicePixelRatio;

  static Size get screenSize => Size(_screenWidth, _screenHeight);
}
