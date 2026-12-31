import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';

part 'book_positions.g.dart';

/// @author wuhb
/// @createdOn 2025/11/19
/// Komga API positions 响应数据模型
@JsonSerializable()
class BookPositions extends Equatable {
  final List<Position> positions;
  final int total;

  const BookPositions({
    required this.positions,
    required this.total,
  });

  factory BookPositions.fromJson(Map<String, dynamic> json) =>
      _$BookPositionsFromJson(json);

  Map<String, dynamic> toJson() => _$BookPositionsToJson(this);

  @override
  List<Object?> get props => [positions, total];
}

@JsonSerializable()
class Position extends Equatable {
  final String href;
  final String? koboSpan;
  final Locations locations;
  final PositionText? text;
  final String? title;
  final String type;

  const Position({
    required this.href,
    this.koboSpan,
    required this.locations,
    this.text,
    this.title,
    required this.type,
  });

  factory Position.fromJson(Map<String, dynamic> json) =>
      _$PositionFromJson(json);

  Map<String, dynamic> toJson() => _$PositionToJson(this);

  @override
  List<Object?> get props => [href, koboSpan, locations, text, title, type];
}

@JsonSerializable()
class Locations extends Equatable {
  @JsonKey(defaultValue: [])
  final List<String> fragments;
  final int position;
  final double progression;
  final double totalProgression;

  const Locations({
    required this.fragments,
    required this.position,
    required this.progression,
    required this.totalProgression,
  });

  factory Locations.fromJson(Map<String, dynamic> json) =>
      _$LocationsFromJson(json);

  Map<String, dynamic> toJson() => _$LocationsToJson(this);

  @override
  List<Object?> get props => [fragments, position, progression, totalProgression];
}

@JsonSerializable()
class PositionText extends Equatable {
  final String? after;
  final String? before;
  final String? highlight;

  const PositionText({
    this.after,
    this.before,
    this.highlight,
  });

  factory PositionText.fromJson(Map<String, dynamic> json) =>
      _$PositionTextFromJson(json);

  Map<String, dynamic> toJson() => _$PositionTextToJson(this);

  @override
  List<Object?> get props => [after, before, highlight];
}

