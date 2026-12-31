import 'package:flutter/widgets.dart';

/// @author illusion
/// @createdOn 2023/10/07
extension WidgetExt on Widget {
  Widget paddingOnly({double? left, double? top, double? right, double? bottom}) => Padding(
      padding: EdgeInsets.only(left: left ?? 0, top: top ?? 0, right: right ?? 0, bottom: bottom ?? 0), child: this);

  Widget paddingSymmetric({double? horizontal, double? vertical}) =>
      Padding(padding: EdgeInsets.symmetric(horizontal: horizontal ?? 0, vertical: vertical ?? 0), child: this);

  Widget sizedBox({double? width, double? height}) => SizedBox(width: width, height: height, child: this);

  Widget expanded({int flex = 1}) => Expanded(flex: flex, child: this);

  Widget positioned({double? left, double? top, double? right, double? bottom}) =>
      Positioned(left: left, top: top, right: right, bottom: bottom, child: this);
}
