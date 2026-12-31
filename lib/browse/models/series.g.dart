// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'series.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Series _$SeriesFromJson(Map<String, dynamic> json) => Series(
  id: json['id'] as String,
  libraryId: json['libraryId'] as String,
  name: json['name'] as String,
  url: json['url'] as String,
  created: DateTime.parse(json['created'] as String),
  lastModified: DateTime.parse(json['lastModified'] as String),
  fileLastModified: DateTime.parse(json['fileLastModified'] as String),
  booksCount: (json['booksCount'] as num).toInt(),
  booksReadCount: (json['booksReadCount'] as num).toInt(),
  booksUnreadCount: (json['booksUnreadCount'] as num).toInt(),
  booksInProgressCount: (json['booksInProgressCount'] as num).toInt(),
  metadata: SeriesMetadata.fromJson(json['metadata'] as Map<String, dynamic>),
  booksMetadata: SeriesBooksMetadata.fromJson(
    json['booksMetadata'] as Map<String, dynamic>,
  ),
  deleted: json['deleted'] as bool,
  oneshot: json['oneshot'] as bool,
);

Map<String, dynamic> _$SeriesToJson(Series instance) => <String, dynamic>{
  'id': instance.id,
  'libraryId': instance.libraryId,
  'name': instance.name,
  'url': instance.url,
  'created': instance.created.toIso8601String(),
  'lastModified': instance.lastModified.toIso8601String(),
  'fileLastModified': instance.fileLastModified.toIso8601String(),
  'booksCount': instance.booksCount,
  'booksReadCount': instance.booksReadCount,
  'booksUnreadCount': instance.booksUnreadCount,
  'booksInProgressCount': instance.booksInProgressCount,
  'metadata': instance.metadata,
  'booksMetadata': instance.booksMetadata,
  'deleted': instance.deleted,
  'oneshot': instance.oneshot,
};

SeriesMetadata _$SeriesMetadataFromJson(Map<String, dynamic> json) =>
    SeriesMetadata(
      status:
          $enumDecodeNullable(_$SeriesStatusEnumMap, json['status']) ??
          SeriesStatus.unknown,
      statusLock: json['statusLock'] as bool,
      title: json['title'] as String,
      titleLock: json['titleLock'] as bool,
      titleSort: json['titleSort'] as String,
      titleSortLock: json['titleSortLock'] as bool,
      summary: json['summary'] as String,
      summaryLock: json['summaryLock'] as bool,
      readingDirection: $enumDecode(
        _$ReadingDirectionEnumMap,
        json['readingDirection'],
      ),
      readingDirectionLock: json['readingDirectionLock'] as bool,
      publisher: json['publisher'] as String,
      publisherLock: json['publisherLock'] as bool,
      ageRating: (json['ageRating'] as num?)?.toInt(),
      ageRatingLock: json['ageRatingLock'] as bool,
      language: json['language'] as String,
      languageLock: json['languageLock'] as bool,
      genres: (json['genres'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      genresLock: json['genresLock'] as bool,
      tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
      tagsLock: json['tagsLock'] as bool,
      totalBookCount: (json['totalBookCount'] as num?)?.toInt(),
      totalBookCountLock: json['totalBookCountLock'] as bool,
      sharingLabels: (json['sharingLabels'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      sharingLabelsLock: json['sharingLabelsLock'] as bool,
      links: (json['links'] as List<dynamic>)
          .map((e) => Link.fromJson(e as Map<String, dynamic>))
          .toList(),
      linksLock: json['linksLock'] as bool,
      alternateTitles: (json['alternateTitles'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      alternateTitlesLock: json['alternateTitlesLock'] as bool,
      created: DateTime.parse(json['created'] as String),
      lastModified: DateTime.parse(json['lastModified'] as String),
    );

Map<String, dynamic> _$SeriesMetadataToJson(SeriesMetadata instance) =>
    <String, dynamic>{
      'status': _$SeriesStatusEnumMap[instance.status]!,
      'statusLock': instance.statusLock,
      'title': instance.title,
      'titleLock': instance.titleLock,
      'titleSort': instance.titleSort,
      'titleSortLock': instance.titleSortLock,
      'summary': instance.summary,
      'summaryLock': instance.summaryLock,
      'readingDirection': _$ReadingDirectionEnumMap[instance.readingDirection]!,
      'readingDirectionLock': instance.readingDirectionLock,
      'publisher': instance.publisher,
      'publisherLock': instance.publisherLock,
      'ageRating': instance.ageRating,
      'ageRatingLock': instance.ageRatingLock,
      'language': instance.language,
      'languageLock': instance.languageLock,
      'genres': instance.genres,
      'genresLock': instance.genresLock,
      'tags': instance.tags,
      'tagsLock': instance.tagsLock,
      'totalBookCount': instance.totalBookCount,
      'totalBookCountLock': instance.totalBookCountLock,
      'sharingLabels': instance.sharingLabels,
      'sharingLabelsLock': instance.sharingLabelsLock,
      'links': instance.links,
      'linksLock': instance.linksLock,
      'alternateTitles': instance.alternateTitles,
      'alternateTitlesLock': instance.alternateTitlesLock,
      'created': instance.created.toIso8601String(),
      'lastModified': instance.lastModified.toIso8601String(),
    };

const _$SeriesStatusEnumMap = {
  SeriesStatus.unknown: '',
  SeriesStatus.ongoing: 'ONGOING',
  SeriesStatus.ended: 'ENDED',
  SeriesStatus.hiatus: 'HIATUS',
  SeriesStatus.abandoned: 'ABANDONED',
};

const _$ReadingDirectionEnumMap = {
  ReadingDirection.unknown: '',
  ReadingDirection.leftToRight: 'LEFT_TO_RIGHT',
  ReadingDirection.rightToLeft: 'RIGHT_TO_LEFT',
  ReadingDirection.vertical: 'VERTICAL',
  ReadingDirection.webtoon: 'WEBTOON',
};

SeriesBooksMetadata _$SeriesBooksMetadataFromJson(Map<String, dynamic> json) =>
    SeriesBooksMetadata(
      authors: (json['authors'] as List<dynamic>)
          .map((e) => Author.fromJson(e as Map<String, dynamic>))
          .toList(),
      tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
      releaseDate: json['releaseDate'] == null
          ? null
          : DateTime.parse(json['releaseDate'] as String),
      summary: json['summary'] as String,
      summaryNumber: json['summaryNumber'] as String,
      created: DateTime.parse(json['created'] as String),
      lastModified: DateTime.parse(json['lastModified'] as String),
    );

Map<String, dynamic> _$SeriesBooksMetadataToJson(
  SeriesBooksMetadata instance,
) => <String, dynamic>{
  'authors': instance.authors,
  'tags': instance.tags,
  'releaseDate': instance.releaseDate?.toIso8601String(),
  'summary': instance.summary,
  'summaryNumber': instance.summaryNumber,
  'created': instance.created.toIso8601String(),
  'lastModified': instance.lastModified.toIso8601String(),
};
