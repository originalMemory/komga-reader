// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'book_positions.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BookPositions _$BookPositionsFromJson(Map<String, dynamic> json) =>
    BookPositions(
      positions: (json['positions'] as List<dynamic>)
          .map((e) => Position.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: (json['total'] as num).toInt(),
    );

Map<String, dynamic> _$BookPositionsToJson(BookPositions instance) =>
    <String, dynamic>{'positions': instance.positions, 'total': instance.total};

Position _$PositionFromJson(Map<String, dynamic> json) => Position(
  href: json['href'] as String,
  koboSpan: json['koboSpan'] as String?,
  locations: Locations.fromJson(json['locations'] as Map<String, dynamic>),
  text: json['text'] == null
      ? null
      : PositionText.fromJson(json['text'] as Map<String, dynamic>),
  title: json['title'] as String?,
  type: json['type'] as String,
);

Map<String, dynamic> _$PositionToJson(Position instance) => <String, dynamic>{
  'href': instance.href,
  'koboSpan': instance.koboSpan,
  'locations': instance.locations,
  'text': instance.text,
  'title': instance.title,
  'type': instance.type,
};

Locations _$LocationsFromJson(Map<String, dynamic> json) => Locations(
  fragments:
      (json['fragments'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      [],
  position: (json['position'] as num).toInt(),
  progression: (json['progression'] as num).toDouble(),
  totalProgression: (json['totalProgression'] as num).toDouble(),
);

Map<String, dynamic> _$LocationsToJson(Locations instance) => <String, dynamic>{
  'fragments': instance.fragments,
  'position': instance.position,
  'progression': instance.progression,
  'totalProgression': instance.totalProgression,
};

PositionText _$PositionTextFromJson(Map<String, dynamic> json) => PositionText(
  after: json['after'] as String?,
  before: json['before'] as String?,
  highlight: json['highlight'] as String?,
);

Map<String, dynamic> _$PositionTextToJson(PositionText instance) =>
    <String, dynamic>{
      'after': instance.after,
      'before': instance.before,
      'highlight': instance.highlight,
    };
