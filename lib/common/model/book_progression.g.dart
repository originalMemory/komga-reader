// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'book_progression.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BookProgression _$BookProgressionFromJson(Map<String, dynamic> json) =>
    BookProgression(
      device: Device.fromJson(json['device'] as Map<String, dynamic>),
      locator: Locator.fromJson(json['locator'] as Map<String, dynamic>),
      modified: DateTime.parse(json['modified'] as String),
    );

Map<String, dynamic> _$BookProgressionToJson(BookProgression instance) =>
    <String, dynamic>{
      'device': instance.device,
      'locator': instance.locator,
      'modified': instance.modified.toIso8601String(),
    };

Device _$DeviceFromJson(Map<String, dynamic> json) =>
    Device(id: json['id'] as String, name: json['name'] as String);

Map<String, dynamic> _$DeviceToJson(Device instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
};

Locator _$LocatorFromJson(Map<String, dynamic> json) => Locator(
  href: json['href'] as String,
  type: json['type'] as String,
  title: json['title'] as String?,
  locations: Locations.fromJson(json['locations'] as Map<String, dynamic>),
);

Map<String, dynamic> _$LocatorToJson(Locator instance) => <String, dynamic>{
  'href': instance.href,
  'type': instance.type,
  'title': instance.title,
  'locations': instance.locations,
};
