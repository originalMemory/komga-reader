import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/platform_value.dart';

part 'novel_read_config.g.dart';

enum NextBookSource {
  series('系列'),
  collection('收藏'),
  readList('阅读列表'),
  library('书库');

  final String label;
  const NextBookSource(this.label);
}

/// EPUB Web 样式配置类
@JsonSerializable()
class EpubWebStyle extends Equatable {
  /// 上边距（单位：逻辑像素）
  final double marginTop;

  /// 下边距（单位：逻辑像素）
  final double marginBottom;

  /// 左右边距（单位：逻辑像素）
  final double marginSide;

  /// 桌面双栏间距百分比。
  final double columnGapPercent;

  /// 字体大小倍数（基于原始字体大小），默认 1.0
  final double fontSizeMultiplier;

  /// 行高倍数，默认 1.5
  final double lineHeightMultiplier;

  /// 字重倍数，默认 1.0
  final double weightMultiplier;

  /// 字间距增量（px），默认 0
  final double letterSpacingAdder;

  /// 词间距增量（px），默认 0
  final double wordSpacingAdder;

  /// 文本对齐方式 ("left", "center", "right", "justify")，默认 "left"
  final String align;

  /// 字体名称，默认 "Default"（使用 EPUB 原始字体）
  final String fontFamily;

  const EpubWebStyle({
    this.marginTop = 0,
    this.marginBottom = 0,
    this.marginSide = 10,
    this.columnGapPercent = 100,
    this.fontSizeMultiplier = 1.0,
    this.lineHeightMultiplier = 1.0,
    this.weightMultiplier = 1.0,
    this.letterSpacingAdder = 0,
    this.wordSpacingAdder = 0,
    this.align = 'justify',
    this.fontFamily = 'Default',
  });

  factory EpubWebStyle.fromJson(Map<String, dynamic> json) => _$EpubWebStyleFromJson(json);
  Map<String, dynamic> toJson() => _$EpubWebStyleToJson(this);

  EpubWebStyle copyWith({
    double? marginTop,
    double? marginBottom,
    double? marginSide,
    double? columnGapPercent,
    double? fontSizeMultiplier,
    double? lineHeightMultiplier,
    double? weightMultiplier,
    double? letterSpacingAdder,
    double? wordSpacingAdder,
    String? align,
    String? fontFamily,
  }) {
    return EpubWebStyle(
      marginTop: marginTop ?? this.marginTop,
      marginBottom: marginBottom ?? this.marginBottom,
      marginSide: marginSide ?? this.marginSide,
      columnGapPercent: columnGapPercent ?? this.columnGapPercent,
      fontSizeMultiplier: fontSizeMultiplier ?? this.fontSizeMultiplier,
      lineHeightMultiplier: lineHeightMultiplier ?? this.lineHeightMultiplier,
      weightMultiplier: weightMultiplier ?? this.weightMultiplier,
      letterSpacingAdder: letterSpacingAdder ?? this.letterSpacingAdder,
      wordSpacingAdder: wordSpacingAdder ?? this.wordSpacingAdder,
      align: align ?? this.align,
      fontFamily: fontFamily ?? this.fontFamily,
    );
  }

  /// 转换为 JSON 格式
  Map<String, dynamic> toJsJson() {
    return {
      'fontSizeMultiplier': fontSizeMultiplier,
      'lineHeightMultiplier': lineHeightMultiplier,
      'weightMultiplier': weightMultiplier,
      'letterSpacingAdder': letterSpacingAdder,
      'wordSpacingAdder': wordSpacingAdder,
      'align': align,
      'fontFamily': fontFamily,
    };
  }

  @override
  List<Object?> get props => [
    marginTop,
    marginBottom,
    marginSide,
    columnGapPercent,
    fontSizeMultiplier,
    lineHeightMultiplier,
    weightMultiplier,
    letterSpacingAdder,
    wordSpacingAdder,
    align,
    fontFamily,
  ];
}

@JsonSerializable()
class EpubReaderUiSettings extends Equatable {
  /// 字号（单位：逻辑像素）
  final double fontSize;

  /// 字距（单位：逻辑像素）
  final double letterSpacing;

  /// 行距（倍数）
  final double lineSpacing;

  /// 段距（单位：em）
  final double paragraphSpacing;

  /// 上边距（单位：逻辑像素）
  final double paddingTop;

  /// 右边距（单位：逻辑像素）
  final double paddingRight;

  /// 下边距（单位：逻辑像素）
  final double paddingBottom;

  /// 左边距（单位：逻辑像素）
  final double paddingLeft;

  const EpubReaderUiSettings({
    this.fontSize = 17.0,
    this.letterSpacing = 0.0,
    this.lineSpacing = 1.4,
    this.paragraphSpacing = 0.3,
    this.paddingTop = 6.0,
    this.paddingRight = 14.0,
    this.paddingBottom = 0.0,
    this.paddingLeft = 14.0,
  });

  factory EpubReaderUiSettings.fromJson(Map<String, dynamic> json) => _$EpubReaderUiSettingsFromJson(json);
  Map<String, dynamic> toJson() => _$EpubReaderUiSettingsToJson(this);

  EpubReaderUiSettings copyWith({
    double? fontSize,
    double? letterSpacing,
    double? lineSpacing,
    double? paragraphSpacing,
    double? paddingTop,
    double? paddingRight,
    double? paddingBottom,
    double? paddingLeft,
  }) {
    return EpubReaderUiSettings(
      fontSize: fontSize ?? this.fontSize,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      paragraphSpacing: paragraphSpacing ?? this.paragraphSpacing,
      paddingTop: paddingTop ?? this.paddingTop,
      paddingRight: paddingRight ?? this.paddingRight,
      paddingBottom: paddingBottom ?? this.paddingBottom,
      paddingLeft: paddingLeft ?? this.paddingLeft,
    );
  }

  TextStyle getTextStyle() => platformTextStyle(fontSize: fontSize, letterSpacing: letterSpacing, height: lineSpacing);

  @override
  List<Object?> get props => [
    fontSize,
    letterSpacing,
    lineSpacing,
    paragraphSpacing,
    paddingTop,
    paddingRight,
    paddingBottom,
    paddingLeft,
  ];
}
