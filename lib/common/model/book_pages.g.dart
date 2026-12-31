// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'book_pages.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BookPageInfo _$BookPageInfoFromJson(Map<String, dynamic> json) => BookPageInfo(
  fileName: json['fileName'] as String,
  height: (json['height'] as num?)?.toInt() ?? 0,
  mediaType: json['mediaType'] as String,
  number: (json['number'] as num).toInt(),
  size: json['size'] as String,
  sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
  width: (json['width'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$BookPageInfoToJson(BookPageInfo instance) =>
    <String, dynamic>{
      'fileName': instance.fileName,
      'height': instance.height,
      'mediaType': instance.mediaType,
      'number': instance.number,
      'size': instance.size,
      'sizeBytes': instance.sizeBytes,
      'width': instance.width,
    };
