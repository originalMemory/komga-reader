import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';

part 'book.g.dart';

@JsonSerializable()
class Book extends Equatable {
  final String id;
  final String seriesId;
  final String seriesTitle;
  final String libraryId;
  final String name;
  final String url;
  final int number;
  final DateTime created;
  final DateTime lastModified;
  final DateTime fileLastModified;
  final int sizeBytes;
  final String size;
  final Media media;
  final BookMetadata metadata;
  final ReadProgress? readProgress;
  final bool deleted;
  final String fileHash;
  final bool oneshot;

  const Book({
    required this.id,
    required this.seriesId,
    required this.seriesTitle,
    required this.libraryId,
    required this.name,
    required this.url,
    required this.number,
    required this.created,
    required this.lastModified,
    required this.fileLastModified,
    required this.sizeBytes,
    required this.size,
    required this.media,
    required this.metadata,
    required this.readProgress,
    required this.deleted,
    required this.fileHash,
    required this.oneshot,
  });

  factory Book.fromJson(Map<String, dynamic> json) => _$BookFromJson(json);
  Map<String, dynamic> toJson() => _$BookToJson(this);

  /// 获取封面 URL
  String getThumbnailUrl(String baseUrl) {
    return '$baseUrl/api/v1/books/$id/thumbnail';
  }

  /// 获取 EPUB 文件 URL
  String getFileUrl(String baseUrl) {
    return '$baseUrl/api/v1/books/$id/file';
  }

  /// 是否有系列：oneshot 为 false 表示有系列
  bool get hasSeries => !oneshot;

  bool get canDownload => !deleted && (media.mediaType == BookMediaType.epubZip || media.mediaType.isManga);

  @override
  List<Object?> get props => [
        id,
        seriesId,
        seriesTitle,
        libraryId,
        name,
        url,
        number,
        created,
        lastModified,
        fileLastModified,
        sizeBytes,
        size,
        media,
        metadata,
        readProgress,
        deleted,
        fileHash,
        oneshot
      ];

  Book withReadProgress(ReadProgress? progress) => Book(
    id: id,
    seriesId: seriesId,
    seriesTitle: seriesTitle,
    libraryId: libraryId,
    name: name,
    url: url,
    number: number,
    created: created,
    lastModified: lastModified,
    fileLastModified: fileLastModified,
    sizeBytes: sizeBytes,
    size: size,
    media: media,
    metadata: metadata,
    readProgress: progress,
    deleted: deleted,
    fileHash: fileHash,
    oneshot: oneshot,
  );
}

@JsonSerializable()
class Media extends Equatable {
  final String status;
  @JsonKey(defaultValue: BookMediaType.unknown)
  final BookMediaType mediaType;
  final int pagesCount;
  final String comment;
  final bool epubDivinaCompatible;
  final bool epubIsKepub;
  final String mediaProfile;

  const Media({
    required this.status,
    required this.mediaType,
    required this.pagesCount,
    required this.comment,
    required this.epubDivinaCompatible,
    required this.epubIsKepub,
    required this.mediaProfile,
  });

  factory Media.fromJson(Map<String, dynamic> json) => _$MediaFromJson(json);
  Map<String, dynamic> toJson() => _$MediaToJson(this);

  @override
  List<Object?> get props => [status, mediaType, pagesCount, comment, epubDivinaCompatible, epubIsKepub, mediaProfile];
}

@JsonSerializable()
class BookMetadata extends Equatable {
  final String title;
  final bool titleLock;
  final String summary;
  final bool summaryLock;
  final String number;
  final bool numberLock;
  final double numberSort;
  final bool numberSortLock;
  final DateTime? releaseDate;
  final bool releaseDateLock;
  final List<Author> authors;
  final bool authorsLock;
  final List<String> tags;
  final bool tagsLock;
  final String isbn;
  final bool isbnLock;
  final List<Link> links;
  final bool linksLock;
  final DateTime created;
  final DateTime lastModified;

  const BookMetadata({
    required this.title,
    required this.titleLock,
    required this.summary,
    required this.summaryLock,
    required this.number,
    required this.numberLock,
    required this.numberSort,
    required this.numberSortLock,
    required this.releaseDate,
    required this.releaseDateLock,
    required this.authors,
    required this.authorsLock,
    required this.tags,
    required this.tagsLock,
    required this.isbn,
    required this.isbnLock,
    required this.links,
    required this.linksLock,
    required this.created,
    required this.lastModified,
  });

  factory BookMetadata.fromJson(Map<String, dynamic> json) => _$BookMetadataFromJson(json);
  Map<String, dynamic> toJson() => _$BookMetadataToJson(this);

  @override
  List<Object?> get props => [
        title,
        titleLock,
        summary,
        summaryLock,
        number,
        numberLock,
        numberSort,
        numberSortLock,
        releaseDate,
        releaseDateLock,
        authors,
        authorsLock,
        tags,
        tagsLock,
        isbn,
        isbnLock,
        links,
        linksLock,
        created,
        lastModified
      ];
}

@JsonSerializable()
class ReadProgress extends Equatable {
  final int page;
  final bool completed;
  final DateTime readDate;
  final DateTime created;
  final DateTime lastModified;
  final String deviceId;
  final String deviceName;

  const ReadProgress({
    required this.page,
    required this.completed,
    required this.readDate,
    required this.created,
    required this.lastModified,
    required this.deviceId,
    required this.deviceName,
  });

  factory ReadProgress.fromJson(Map<String, dynamic> json) => _$ReadProgressFromJson(json);
  Map<String, dynamic> toJson() => _$ReadProgressToJson(this);

  @override
  List<Object?> get props => [page, completed, readDate, created, lastModified, deviceId, deviceName];
}

@JsonSerializable()
class Author extends Equatable {
  final String name;
  final String role;

  const Author({
    required this.name,
    required this.role,
  });

  factory Author.fromJson(Map<String, dynamic> json) => _$AuthorFromJson(json);
  Map<String, dynamic> toJson() => _$AuthorToJson(this);

  @override
  List<Object?> get props => [name, role];
}

@JsonSerializable()
class Link extends Equatable {
  final String label;
  final String url;

  const Link({
    required this.label,
    required this.url,
  });

  factory Link.fromJson(Map<String, dynamic> json) => _$LinkFromJson(json);
  Map<String, dynamic> toJson() => _$LinkToJson(this);

  @override
  List<Object?> get props => [label, url];
}

@JsonEnum(valueField: 'value')
enum BookMediaType {
  unknown('unknown'),
  mangaZip('application/zip'),
  mangaCbz('application/cbz'),
  pdf('application/pdf'),
  epubZip('application/epub+zip');

  final String value;

  const BookMediaType(this.value);

  bool get isManga => this == mangaZip || this == mangaCbz;
  bool get isPaged => isManga || this == pdf;

  String name({bool compact = false}) {
    switch (this) {
      case BookMediaType.unknown:
        return '未知';
      case BookMediaType.mangaZip:
        return compact ? 'ZIP' : '漫画 ZIP';
      case BookMediaType.mangaCbz:
        return compact ? 'CBZ' : '漫画 CBZ';
      case BookMediaType.pdf:
        return 'PDF';
      case BookMediaType.epubZip:
        return compact ? 'EPUB' : '小说 EPUB';
    }
  }
}
