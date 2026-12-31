import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'komga_collection.g.dart';

/// Komga API `Collection`（收藏）DTO，成员为 [seriesIds]（系列维度）。
@JsonSerializable()
class KomgaCollection extends Equatable {
  final String id;
  final String name;
  final bool ordered;
  final List<String> seriesIds;
  final DateTime createdDate;
  final DateTime lastModifiedDate;
  final bool filtered;

  const KomgaCollection({
    required this.id,
    required this.name,
    required this.ordered,
    required this.seriesIds,
    required this.createdDate,
    required this.lastModifiedDate,
    required this.filtered,
  });

  factory KomgaCollection.fromJson(Map<String, dynamic> json) => _$KomgaCollectionFromJson(json);
  Map<String, dynamic> toJson() => _$KomgaCollectionToJson(this);

  @override
  List<Object?> get props => [
        id,
        name,
        ordered,
        seriesIds,
        createdDate,
        lastModifiedDate,
        filtered,
      ];
}
