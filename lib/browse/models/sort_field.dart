import 'package:equatable/equatable.dart';

/// @author wuhb
/// @createdOn 2025/11/27
/// 排序字段
class SortField extends Equatable {
  final String value;
  final String name;

  const SortField({required this.value, required this.name});

  @override
  List<Object?> get props => [value, name];
}

/// @author wuhb
/// @createdOn 2025/11/27
/// 系列排序字段列表
const List<SortField> seriesSortFields = [
  SortField(value: 'lastModifiedDate', name: '更新时间'),
  SortField(value: 'metadata.titleSort', name: '名称'),
  SortField(value: 'createdDate', name: '添加时间'),
  SortField(value: 'readDate', name: '阅读日期'),
  SortField(value: 'booksMetadata.releaseDate', name: '发布日期'),
  SortField(value: 'name', name: '文件夹名'),
  SortField(value: 'booksCount', name: '图书数量'),
  SortField(value: 'random', name: '随机'),
];

/// @author wuhb
/// @createdOn 2025/11/27
/// 图书排序字段列表
const List<SortField> bookSortFields = [
  SortField(value: 'lastModifiedDate', name: '更新时间'),
  SortField(value: 'series,metadata.numberSort', name: '系列'),
  SortField(value: 'metadata.title', name: '名称'),
  SortField(value: 'createdDate', name: '添加时间'),
  SortField(value: 'metadata.releaseDate', name: '发布日期'),
  SortField(value: 'readProgress.readDate', name: '阅读日期'),
  SortField(value: 'fileSize', name: '文件大小'),
  SortField(value: 'name', name: '文件名'),
  SortField(value: 'media.pagesCount', name: '页数'),
];

/// @author wuhb
/// @createdOn 2025/11/27
/// 排序方向枚举
enum SortDirection {
  asc('asc', '升序'),
  desc('desc', '降序');

  final String value;
  final String label;

  const SortDirection(this.value, this.label);
}
