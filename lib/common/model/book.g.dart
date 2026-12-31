// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'book.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Book _$BookFromJson(Map<String, dynamic> json) => Book(
  id: json['id'] as String,
  seriesId: json['seriesId'] as String,
  seriesTitle: json['seriesTitle'] as String,
  libraryId: json['libraryId'] as String,
  name: json['name'] as String,
  url: json['url'] as String,
  number: (json['number'] as num).toInt(),
  created: DateTime.parse(json['created'] as String),
  lastModified: DateTime.parse(json['lastModified'] as String),
  fileLastModified: DateTime.parse(json['fileLastModified'] as String),
  sizeBytes: (json['sizeBytes'] as num).toInt(),
  size: json['size'] as String,
  media: Media.fromJson(json['media'] as Map<String, dynamic>),
  metadata: BookMetadata.fromJson(json['metadata'] as Map<String, dynamic>),
  readProgress: json['readProgress'] == null
      ? null
      : ReadProgress.fromJson(json['readProgress'] as Map<String, dynamic>),
  deleted: json['deleted'] as bool,
  fileHash: json['fileHash'] as String,
  oneshot: json['oneshot'] as bool,
);

Map<String, dynamic> _$BookToJson(Book instance) => <String, dynamic>{
  'id': instance.id,
  'seriesId': instance.seriesId,
  'seriesTitle': instance.seriesTitle,
  'libraryId': instance.libraryId,
  'name': instance.name,
  'url': instance.url,
  'number': instance.number,
  'created': instance.created.toIso8601String(),
  'lastModified': instance.lastModified.toIso8601String(),
  'fileLastModified': instance.fileLastModified.toIso8601String(),
  'sizeBytes': instance.sizeBytes,
  'size': instance.size,
  'media': instance.media,
  'metadata': instance.metadata,
  'readProgress': instance.readProgress,
  'deleted': instance.deleted,
  'fileHash': instance.fileHash,
  'oneshot': instance.oneshot,
};

Media _$MediaFromJson(Map<String, dynamic> json) => Media(
  status: json['status'] as String,
  mediaType:
      $enumDecodeNullable(_$BookMediaTypeEnumMap, json['mediaType']) ??
      BookMediaType.unknown,
  pagesCount: (json['pagesCount'] as num).toInt(),
  comment: json['comment'] as String,
  epubDivinaCompatible: json['epubDivinaCompatible'] as bool,
  epubIsKepub: json['epubIsKepub'] as bool,
  mediaProfile: json['mediaProfile'] as String,
);

Map<String, dynamic> _$MediaToJson(Media instance) => <String, dynamic>{
  'status': instance.status,
  'mediaType': _$BookMediaTypeEnumMap[instance.mediaType]!,
  'pagesCount': instance.pagesCount,
  'comment': instance.comment,
  'epubDivinaCompatible': instance.epubDivinaCompatible,
  'epubIsKepub': instance.epubIsKepub,
  'mediaProfile': instance.mediaProfile,
};

const _$BookMediaTypeEnumMap = {
  BookMediaType.unknown: 'unknown',
  BookMediaType.mangaZip: 'application/zip',
  BookMediaType.mangaCbz: 'application/cbz',
  BookMediaType.pdf: 'application/pdf',
  BookMediaType.epubZip: 'application/epub+zip',
};

BookMetadata _$BookMetadataFromJson(Map<String, dynamic> json) => BookMetadata(
  title: json['title'] as String,
  titleLock: json['titleLock'] as bool,
  summary: json['summary'] as String,
  summaryLock: json['summaryLock'] as bool,
  number: json['number'] as String,
  numberLock: json['numberLock'] as bool,
  numberSort: (json['numberSort'] as num).toDouble(),
  numberSortLock: json['numberSortLock'] as bool,
  releaseDate: json['releaseDate'] == null
      ? null
      : DateTime.parse(json['releaseDate'] as String),
  releaseDateLock: json['releaseDateLock'] as bool,
  authors: (json['authors'] as List<dynamic>)
      .map((e) => Author.fromJson(e as Map<String, dynamic>))
      .toList(),
  authorsLock: json['authorsLock'] as bool,
  tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList(),
  tagsLock: json['tagsLock'] as bool,
  isbn: json['isbn'] as String,
  isbnLock: json['isbnLock'] as bool,
  links: (json['links'] as List<dynamic>)
      .map((e) => Link.fromJson(e as Map<String, dynamic>))
      .toList(),
  linksLock: json['linksLock'] as bool,
  created: DateTime.parse(json['created'] as String),
  lastModified: DateTime.parse(json['lastModified'] as String),
);

Map<String, dynamic> _$BookMetadataToJson(BookMetadata instance) =>
    <String, dynamic>{
      'title': instance.title,
      'titleLock': instance.titleLock,
      'summary': instance.summary,
      'summaryLock': instance.summaryLock,
      'number': instance.number,
      'numberLock': instance.numberLock,
      'numberSort': instance.numberSort,
      'numberSortLock': instance.numberSortLock,
      'releaseDate': instance.releaseDate?.toIso8601String(),
      'releaseDateLock': instance.releaseDateLock,
      'authors': instance.authors,
      'authorsLock': instance.authorsLock,
      'tags': instance.tags,
      'tagsLock': instance.tagsLock,
      'isbn': instance.isbn,
      'isbnLock': instance.isbnLock,
      'links': instance.links,
      'linksLock': instance.linksLock,
      'created': instance.created.toIso8601String(),
      'lastModified': instance.lastModified.toIso8601String(),
    };

ReadProgress _$ReadProgressFromJson(Map<String, dynamic> json) => ReadProgress(
  page: (json['page'] as num).toInt(),
  completed: json['completed'] as bool,
  readDate: DateTime.parse(json['readDate'] as String),
  created: DateTime.parse(json['created'] as String),
  lastModified: DateTime.parse(json['lastModified'] as String),
  deviceId: json['deviceId'] as String,
  deviceName: json['deviceName'] as String,
);

Map<String, dynamic> _$ReadProgressToJson(ReadProgress instance) =>
    <String, dynamic>{
      'page': instance.page,
      'completed': instance.completed,
      'readDate': instance.readDate.toIso8601String(),
      'created': instance.created.toIso8601String(),
      'lastModified': instance.lastModified.toIso8601String(),
      'deviceId': instance.deviceId,
      'deviceName': instance.deviceName,
    };

Author _$AuthorFromJson(Map<String, dynamic> json) =>
    Author(name: json['name'] as String, role: json['role'] as String);

Map<String, dynamic> _$AuthorToJson(Author instance) => <String, dynamic>{
  'name': instance.name,
  'role': instance.role,
};

Link _$LinkFromJson(Map<String, dynamic> json) =>
    Link(label: json['label'] as String, url: json['url'] as String);

Map<String, dynamic> _$LinkToJson(Link instance) => <String, dynamic>{
  'label': instance.label,
  'url': instance.url,
};
