import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';
import 'package:komga_reader/common/model/book_positions.dart';

part 'book_progression.g.dart';

/// @author wuhb
/// @createdOn 2025/11/19
/// Komga API progression 数据模型
@JsonSerializable()
class BookProgression extends Equatable {
  final Device device;
  final Locator locator;
  final DateTime modified;

  const BookProgression({
    required this.device,
    required this.locator,
    required this.modified,
  });

  factory BookProgression.fromJson(Map<String, dynamic> json) =>
      _$BookProgressionFromJson(json);

  Map<String, dynamic> toJson() => _$BookProgressionToJson(this);

  @override
  List<Object?> get props => [device, locator, modified];
}

@JsonSerializable()
class Device extends Equatable {
  final String id;
  final String name;

  const Device({
    required this.id,
    required this.name,
  });

  factory Device.fromJson(Map<String, dynamic> json) => _$DeviceFromJson(json);

  Map<String, dynamic> toJson() => _$DeviceToJson(this);

  @override
  List<Object?> get props => [id, name];
}


@JsonSerializable()
class Locator extends Equatable {
  final String href;
  final String type;
  final String? title;
  final Locations locations;

  const Locator({
    required this.href,
    required this.type,
    this.title,
    required this.locations,
  });

  factory Locator.fromJson(Map<String, dynamic> json) => _$LocatorFromJson(json);

  Map<String, dynamic> toJson() => _$LocatorToJson(this);

  @override
  List<Object?> get props => [href, type, title, locations];
}
