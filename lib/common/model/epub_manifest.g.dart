// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'epub_manifest.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EpubManifest _$EpubManifestFromJson(Map<String, dynamic> json) => EpubManifest(
  context: json['context'] as String,
  metadata: EpubMetadata.fromJson(json['metadata'] as Map<String, dynamic>),
  links: (json['links'] as List<dynamic>)
      .map((e) => EpubLink.fromJson(e as Map<String, dynamic>))
      .toList(),
  images: (json['images'] as List<dynamic>)
      .map((e) => EpubLink.fromJson(e as Map<String, dynamic>))
      .toList(),
  readingOrder: (json['readingOrder'] as List<dynamic>)
      .map((e) => EpubLink.fromJson(e as Map<String, dynamic>))
      .toList(),
  resources: (json['resources'] as List<dynamic>)
      .map((e) => EpubLink.fromJson(e as Map<String, dynamic>))
      .toList(),
  toc: (json['toc'] as List<dynamic>)
      .map((e) => EpubTocItem.fromJson(e as Map<String, dynamic>))
      .toList(),
  landmarks: (json['landmarks'] as List<dynamic>)
      .map((e) => EpubLink.fromJson(e as Map<String, dynamic>))
      .toList(),
  pageList: (json['pageList'] as List<dynamic>)
      .map((e) => EpubLink.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$EpubManifestToJson(EpubManifest instance) =>
    <String, dynamic>{
      'context': instance.context,
      'metadata': instance.metadata,
      'links': instance.links,
      'images': instance.images,
      'readingOrder': instance.readingOrder,
      'resources': instance.resources,
      'toc': instance.toc,
      'landmarks': instance.landmarks,
      'pageList': instance.pageList,
    };

EpubMetadata _$EpubMetadataFromJson(Map<String, dynamic> json) => EpubMetadata(
  title: json['title'] as String,
  conformsTo: json['conformsTo'] as String,
  modified: DateTime.parse(json['modified'] as String),
  published: json['published'] as String?,
  language: json['language'] as String?,
  contributor: (json['contributor'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  description: json['description'] as String?,
  numberOfPages: (json['numberOfPages'] as num?)?.toInt(),
  belongsTo: json['belongsTo'] == null
      ? null
      : EpubBelongsTo.fromJson(json['belongsTo'] as Map<String, dynamic>),
  rendition: json['rendition'] == null
      ? null
      : EpubRendition.fromJson(json['rendition'] as Map<String, dynamic>),
);

Map<String, dynamic> _$EpubMetadataToJson(EpubMetadata instance) =>
    <String, dynamic>{
      'title': instance.title,
      'conformsTo': instance.conformsTo,
      'modified': instance.modified.toIso8601String(),
      'published': instance.published,
      'language': instance.language,
      'contributor': instance.contributor,
      'description': instance.description,
      'numberOfPages': instance.numberOfPages,
      'belongsTo': instance.belongsTo,
      'rendition': instance.rendition,
    };

EpubBelongsTo _$EpubBelongsToFromJson(Map<String, dynamic> json) =>
    EpubBelongsTo(
      series: (json['series'] as List<dynamic>?)
          ?.map((e) => EpubSeries.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$EpubBelongsToToJson(EpubBelongsTo instance) =>
    <String, dynamic>{'series': instance.series};

EpubSeries _$EpubSeriesFromJson(Map<String, dynamic> json) => EpubSeries(
  name: json['name'] as String,
  position: (json['position'] as num).toDouble(),
);

Map<String, dynamic> _$EpubSeriesToJson(EpubSeries instance) =>
    <String, dynamic>{'name': instance.name, 'position': instance.position};

EpubRendition _$EpubRenditionFromJson(Map<String, dynamic> json) =>
    EpubRendition(layout: json['layout'] as String);

Map<String, dynamic> _$EpubRenditionToJson(EpubRendition instance) =>
    <String, dynamic>{'layout': instance.layout};

EpubLink _$EpubLinkFromJson(Map<String, dynamic> json) => EpubLink(
  rel: json['rel'] as String?,
  href: json['href'] as String,
  type: json['type'] as String?,
  title: json['title'] as String?,
);

Map<String, dynamic> _$EpubLinkToJson(EpubLink instance) => <String, dynamic>{
  'rel': instance.rel,
  'href': instance.href,
  'type': instance.type,
  'title': instance.title,
};

EpubTocItem _$EpubTocItemFromJson(Map<String, dynamic> json) => EpubTocItem(
  title: json['title'] as String,
  href: json['href'] as String,
  children: (json['children'] as List<dynamic>?)
      ?.map((e) => EpubTocItem.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$EpubTocItemToJson(EpubTocItem instance) =>
    <String, dynamic>{
      'title': instance.title,
      'href': instance.href,
      'children': instance.children,
    };
