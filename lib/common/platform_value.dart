import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// @author wuhb
/// @createdOn 2025/11/22
T platformValue<T>({required T android, required T ios}) {
  if (Platform.isAndroid) {
    return android;
  }
  return ios;
}

/// 判断是否为桌面平台
bool get isDesktop => Platform.isWindows || Platform.isMacOS || Platform.isLinux;

bool isTablet(Size size) => !isDesktop && size.shortestSide >= 600;

bool isLargeScreen(Size size) => isDesktop || isTablet(size);

late final Directory appDataDirectory;

Future<void> initAppDataDirectory(String folder) async {
  final root = await (Platform.isWindows ? getApplicationSupportDirectory() : getApplicationDocumentsDirectory());
  appDataDirectory = Directory('${root.path}/$folder');
}

String? get platformFont => isDesktop ? 'Microsoft YaHei' : null;

/// 创建 textStyle，自动应用平台字体
/// [fontSize] 字体大小
/// [fontWeight] 字体粗细
/// [color] 字体颜色
/// [letterSpacing] 字符间距
/// [height] 行高
/// [decoration] 文本装饰
/// [decorationColor] 装饰颜色
/// [decorationStyle] 装饰样式
TextStyle platformTextStyle({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? letterSpacing,
  double? height,
  TextDecoration? decoration,
  Color? decorationColor,
  TextDecorationStyle? decorationStyle,
}) {
  return TextStyle(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
    fontFamily: platformFont,
    decoration: decoration,
    decorationColor: decorationColor,
    decorationStyle: decorationStyle,
  );
}
