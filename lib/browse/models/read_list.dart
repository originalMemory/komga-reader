import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'read_list.g.dart';

/// @author illusion
/// @createdOn 2025/12/20
/// 阅读列表模型
@JsonSerializable()
class ReadList extends Equatable {
  final String id;
  final String name;
  final String summary;
  final bool ordered;
  final List<String> bookIds;
  final DateTime createdDate;
  final DateTime lastModifiedDate;
  final bool filtered;

  const ReadList({
    required this.id,
    required this.name,
    required this.summary,
    required this.ordered,
    required this.bookIds,
    required this.createdDate,
    required this.lastModifiedDate,
    required this.filtered,
  });

  factory ReadList.fromJson(Map<String, dynamic> json) => _$ReadListFromJson(json);
  Map<String, dynamic> toJson() => _$ReadListToJson(this);

  @override
  List<Object?> get props => [
        id,
        name,
        summary,
        ordered,
        bookIds,
        createdDate,
        lastModifiedDate,
        filtered,
      ];
}

