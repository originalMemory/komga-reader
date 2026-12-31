// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'common_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Pageable _$PageableFromJson(Map<String, dynamic> json) => Pageable(
  pageNumber: (json['pageNumber'] as num).toInt(),
  pageSize: (json['pageSize'] as num).toInt(),
  sort: Sort.fromJson(json['sort'] as Map<String, dynamic>),
  offset: (json['offset'] as num).toInt(),
  paged: json['paged'] as bool,
  unpaged: json['unpaged'] as bool,
);

Map<String, dynamic> _$PageableToJson(Pageable instance) => <String, dynamic>{
  'pageNumber': instance.pageNumber,
  'pageSize': instance.pageSize,
  'sort': instance.sort,
  'offset': instance.offset,
  'paged': instance.paged,
  'unpaged': instance.unpaged,
};

Sort _$SortFromJson(Map<String, dynamic> json) => Sort(
  empty: json['empty'] as bool,
  sorted: json['sorted'] as bool,
  unsorted: json['unsorted'] as bool,
);

Map<String, dynamic> _$SortToJson(Sort instance) => <String, dynamic>{
  'empty': instance.empty,
  'sorted': instance.sorted,
  'unsorted': instance.unsorted,
};
