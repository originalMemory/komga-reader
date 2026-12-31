import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../common/model/book.dart';
import 'series.dart';

part 'common_list.g.dart';

/// @author wuhb
/// @createdOn 2025/11/15
class CommonList<T> extends Equatable {
  final List<T> content;
  final Pageable pageable;
  final bool first;
  final bool last;
  final int totalElements;
  final int totalPages;
  final int numberOfElements;
  final bool empty;
  final Sort sort;
  final int size;
  final int number;

  const CommonList({
    required this.content,
    required this.pageable,
    required this.first,
    required this.last,
    required this.totalElements,
    required this.totalPages,
    required this.numberOfElements,
    required this.empty,
    required this.sort,
    required this.size,
    required this.number,
  });

  factory CommonList.fromJson(Map<String, dynamic> json, {required T Function(dynamic json) contentFromJson}) {
    return CommonList(
      content: (json['content'] as List<dynamic>).map((e) => contentFromJson(e as Map<String, dynamic>)).toList(),
      pageable: Pageable.fromJson(json['pageable'] as Map<String, dynamic>),
      first: json['first'] as bool,
      last: json['last'] as bool,
      totalElements: json['totalElements'] as int,
      totalPages: json['totalPages'] as int,
      numberOfElements: json['numberOfElements'] as int,
      empty: json['empty'] as bool,
      sort: Sort.fromJson(json['sort'] as Map<String, dynamic>),
      size: json['size'] as int,
      number: json['number'] as int,
    );
  }

  @override
  List<Object?> get props =>
      [content, pageable, first, last, totalElements, totalPages, numberOfElements, empty, sort, size, number];
}

typedef BookList = CommonList<Book>;

typedef SeriesList = CommonList<Series>;

@JsonSerializable()
class Pageable extends Equatable {
  final int pageNumber;
  final int pageSize;
  final Sort sort;
  final int offset;
  final bool paged;
  final bool unpaged;

  const Pageable({
    required this.pageNumber,
    required this.pageSize,
    required this.sort,
    required this.offset,
    required this.paged,
    required this.unpaged,
  });

  factory Pageable.fromJson(Map<String, dynamic> json) => _$PageableFromJson(json);
  Map<String, dynamic> toJson() => _$PageableToJson(this);

  @override
  List<Object?> get props => [pageNumber, pageSize, sort, offset, paged, unpaged];
}

@JsonSerializable()
class Sort extends Equatable {
  final bool empty;
  final bool sorted;
  final bool unsorted;

  const Sort({required this.empty, required this.sorted, required this.unsorted});

  factory Sort.fromJson(Map<String, dynamic> json) => _$SortFromJson(json);
  Map<String, dynamic> toJson() => _$SortToJson(this);

  @override
  List<Object?> get props => [empty, sorted, unsorted];
}
