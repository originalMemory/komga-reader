// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'novel_read_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EpubWebStyle _$EpubWebStyleFromJson(Map<String, dynamic> json) => EpubWebStyle(
  marginTop: (json['marginTop'] as num?)?.toDouble() ?? 0,
  marginBottom: (json['marginBottom'] as num?)?.toDouble() ?? 0,
  marginSide: (json['marginSide'] as num?)?.toDouble() ?? 10,
  columnGapPercent: (json['columnGapPercent'] as num?)?.toDouble() ?? 100,
  fontSizeMultiplier: (json['fontSizeMultiplier'] as num?)?.toDouble() ?? 1.0,
  lineHeightMultiplier:
      (json['lineHeightMultiplier'] as num?)?.toDouble() ?? 1.0,
  weightMultiplier: (json['weightMultiplier'] as num?)?.toDouble() ?? 1.0,
  letterSpacingAdder: (json['letterSpacingAdder'] as num?)?.toDouble() ?? 0,
  wordSpacingAdder: (json['wordSpacingAdder'] as num?)?.toDouble() ?? 0,
  align: json['align'] as String? ?? 'justify',
  fontFamily: json['fontFamily'] as String? ?? 'Default',
);

Map<String, dynamic> _$EpubWebStyleToJson(EpubWebStyle instance) =>
    <String, dynamic>{
      'marginTop': instance.marginTop,
      'marginBottom': instance.marginBottom,
      'marginSide': instance.marginSide,
      'columnGapPercent': instance.columnGapPercent,
      'fontSizeMultiplier': instance.fontSizeMultiplier,
      'lineHeightMultiplier': instance.lineHeightMultiplier,
      'weightMultiplier': instance.weightMultiplier,
      'letterSpacingAdder': instance.letterSpacingAdder,
      'wordSpacingAdder': instance.wordSpacingAdder,
      'align': instance.align,
      'fontFamily': instance.fontFamily,
    };

EpubReaderUiSettings _$EpubReaderUiSettingsFromJson(
  Map<String, dynamic> json,
) => EpubReaderUiSettings(
  fontSize: (json['fontSize'] as num?)?.toDouble() ?? 17.0,
  letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.0,
  lineSpacing: (json['lineSpacing'] as num?)?.toDouble() ?? 1.4,
  paragraphSpacing: (json['paragraphSpacing'] as num?)?.toDouble() ?? 0.3,
  paddingTop: (json['paddingTop'] as num?)?.toDouble() ?? 6.0,
  paddingRight: (json['paddingRight'] as num?)?.toDouble() ?? 14.0,
  paddingBottom: (json['paddingBottom'] as num?)?.toDouble() ?? 0.0,
  paddingLeft: (json['paddingLeft'] as num?)?.toDouble() ?? 14.0,
);

Map<String, dynamic> _$EpubReaderUiSettingsToJson(
  EpubReaderUiSettings instance,
) => <String, dynamic>{
  'fontSize': instance.fontSize,
  'letterSpacing': instance.letterSpacing,
  'lineSpacing': instance.lineSpacing,
  'paragraphSpacing': instance.paragraphSpacing,
  'paddingTop': instance.paddingTop,
  'paddingRight': instance.paddingRight,
  'paddingBottom': instance.paddingBottom,
  'paddingLeft': instance.paddingLeft,
};
