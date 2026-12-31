import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';

part 'book_pages.g.dart';

/// @author wuhb
/// @createdOn 2025/01/XX
/// Komga API 图书页面信息响应数据模型
@JsonSerializable()
class BookPageInfo extends Equatable {
  final String fileName;
  @JsonKey(defaultValue: 0)
  final int height;
  final String mediaType;
  final int number;
  final String size;
  // PDF 按需渲染，服务端可能没有单页文件大小。
  @JsonKey(defaultValue: 0)
  final int sizeBytes;
  @JsonKey(defaultValue: 0)
  final int width;

  const BookPageInfo({
    required this.fileName,
    required this.height,
    required this.mediaType,
    required this.number,
    required this.size,
    required this.sizeBytes,
    required this.width,
  });

  factory BookPageInfo.fromJson(Map<String, dynamic> json) =>
      _$BookPageInfoFromJson(json);

  Map<String, dynamic> toJson() => _$BookPageInfoToJson(this);

  @override
  List<Object?> get props => [fileName, height, mediaType, number, size, sizeBytes, width];
}
