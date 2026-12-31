import 'package:collection/collection.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';
import 'package:komga_reader/common/model/book.dart';

part 'series.g.dart';

@JsonEnum(valueField: 'value')
enum SeriesStatus {
  unknown(''),
  ongoing('ONGOING'),
  ended('ENDED'),
  hiatus('HIATUS'),
  abandoned('ABANDONED');

  final String value;

  const SeriesStatus(this.value);

  String name() {
    switch (this) {
      case SeriesStatus.unknown:
        return '未知';
      case SeriesStatus.ongoing:
        return '连载中';
      case SeriesStatus.ended:
        return '已完结';
      case SeriesStatus.hiatus:
        return '暂停连载';
      case SeriesStatus.abandoned:
        return '已放弃';
    }
  }
}

@JsonEnum(valueField: 'value')
enum ReadingDirection {
  unknown(''),
  leftToRight('LEFT_TO_RIGHT'),
  rightToLeft('RIGHT_TO_LEFT'),
  vertical('VERTICAL'),
  webtoon('WEBTOON');

  final String value;

  const ReadingDirection(this.value);

  String name() {
    switch (this) {
      case ReadingDirection.unknown:
        return '未知';
      case ReadingDirection.leftToRight:
        return '从左到右';
      case ReadingDirection.rightToLeft:
        return '从右到左';
      case ReadingDirection.vertical:
        return '垂直';
      case ReadingDirection.webtoon:
        return '条漫';
    }
  }
}

enum Language {
  unknown(''),
  zh('zh'),
  zhCn('zh-CN'),
  zhTw('zh-TW'),
  zhHk('zh-HK'),
  en('en'),
  enUs('en-US'),
  enGb('en-GB'),
  ja('ja'),
  ko('ko'),
  fr('fr'),
  de('de'),
  ru('ru');

  final String value;

  const Language(this.value);

  String name() {
    switch (this) {
      case Language.unknown:
        return '未知';
      case Language.zh:
        return '中文';
      case Language.zhCn:
        return '简体中文';
      case Language.zhTw:
        return '繁体中文（台湾）';
      case Language.zhHk:
        return '繁体中文（香港）';
      case Language.en:
        return '英语';
      case Language.enUs:
        return '英语（美国）';
      case Language.enGb:
        return '英语（英国）';
      case Language.ja:
        return '日语';
      case Language.ko:
        return '韩语';
      case Language.fr:
        return '法语';
      case Language.de:
        return '德语';
      case Language.ru:
        return '俄语';
    }
  }

  static Language? fromValue(String value) {
    return Language.values.firstWhereOrNull((element) => element.value == value);
  }
}

@JsonSerializable()
class Series extends Equatable {
  final String id;
  final String libraryId;
  final String name;
  final String url;
  final DateTime created;
  final DateTime lastModified;
  final DateTime fileLastModified;
  final int booksCount;
  final int booksReadCount;
  final int booksUnreadCount;
  final int booksInProgressCount;
  final SeriesMetadata metadata;
  final SeriesBooksMetadata booksMetadata;
  final bool deleted;
  final bool oneshot;

  const Series({
    required this.id,
    required this.libraryId,
    required this.name,
    required this.url,
    required this.created,
    required this.lastModified,
    required this.fileLastModified,
    required this.booksCount,
    required this.booksReadCount,
    required this.booksUnreadCount,
    required this.booksInProgressCount,
    required this.metadata,
    required this.booksMetadata,
    required this.deleted,
    required this.oneshot,
  });

  factory Series.fromJson(Map<String, dynamic> json) => _$SeriesFromJson(json);
  Map<String, dynamic> toJson() => _$SeriesToJson(this);

  bool get isUnread => oneshot && booksUnreadCount > 0;
  int get showCount => oneshot ? 0 : booksCount - booksReadCount;

  @override
  List<Object?> get props => [
        id,
        libraryId,
        name,
        url,
        created,
        lastModified,
        fileLastModified,
        booksCount,
        booksReadCount,
        booksUnreadCount,
        booksInProgressCount,
        metadata,
        booksMetadata,
        deleted,
        oneshot,
      ];
}

@JsonSerializable()
class SeriesMetadata extends Equatable {
  @JsonKey(defaultValue: SeriesStatus.unknown)
  final SeriesStatus status;
  final bool statusLock;
  final String title;
  final bool titleLock;
  final String titleSort;
  final bool titleSortLock;
  final String summary;
  final bool summaryLock;
  final ReadingDirection readingDirection;
  final bool readingDirectionLock;
  final String publisher;
  final bool publisherLock;
  final int? ageRating;
  final bool ageRatingLock;
  final String language;
  final bool languageLock;
  final List<String> genres;
  final bool genresLock;
  final List<String> tags;
  final bool tagsLock;
  final int? totalBookCount;
  final bool totalBookCountLock;
  final List<String> sharingLabels;
  final bool sharingLabelsLock;
  final List<Link> links;
  final bool linksLock;
  final List<String> alternateTitles;
  final bool alternateTitlesLock;
  final DateTime created;
  final DateTime lastModified;

  const SeriesMetadata({
    required this.status,
    required this.statusLock,
    required this.title,
    required this.titleLock,
    required this.titleSort,
    required this.titleSortLock,
    required this.summary,
    required this.summaryLock,
    required this.readingDirection,
    required this.readingDirectionLock,
    required this.publisher,
    required this.publisherLock,
    required this.ageRating,
    required this.ageRatingLock,
    required this.language,
    required this.languageLock,
    required this.genres,
    required this.genresLock,
    required this.tags,
    required this.tagsLock,
    required this.totalBookCount,
    required this.totalBookCountLock,
    required this.sharingLabels,
    required this.sharingLabelsLock,
    required this.links,
    required this.linksLock,
    required this.alternateTitles,
    required this.alternateTitlesLock,
    required this.created,
    required this.lastModified,
  });

  factory SeriesMetadata.fromJson(Map<String, dynamic> json) => _$SeriesMetadataFromJson(json);
  Map<String, dynamic> toJson() => _$SeriesMetadataToJson(this);

  @override
  List<Object?> get props => [
        status,
        statusLock,
        title,
        titleLock,
        titleSort,
        titleSortLock,
        summary,
        summaryLock,
        readingDirection,
        readingDirectionLock,
        publisher,
        publisherLock,
        ageRating,
        ageRatingLock,
        language,
        languageLock,
        genres,
        genresLock,
        tags,
        tagsLock,
        totalBookCount,
        totalBookCountLock,
        sharingLabels,
        sharingLabelsLock,
        links,
        linksLock,
        alternateTitles,
        alternateTitlesLock,
        created,
        lastModified,
      ];
}

@JsonSerializable()
class SeriesBooksMetadata extends Equatable {
  final List<Author> authors;
  final List<String> tags;
  final DateTime? releaseDate;
  final String summary;
  final String summaryNumber;
  final DateTime created;
  final DateTime lastModified;

  const SeriesBooksMetadata({
    required this.authors,
    required this.tags,
    required this.releaseDate,
    required this.summary,
    required this.summaryNumber,
    required this.created,
    required this.lastModified,
  });

  factory SeriesBooksMetadata.fromJson(Map<String, dynamic> json) => _$SeriesBooksMetadataFromJson(json);
  Map<String, dynamic> toJson() => _$SeriesBooksMetadataToJson(this);

  @override
  List<Object?> get props => [
        authors,
        tags,
        releaseDate,
        summary,
        summaryNumber,
        created,
        lastModified,
      ];
}

