import 'package:equatable/equatable.dart';
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/browse/models/series_info_row_vo.dart';

/// @author wuhb
/// @createdOn 2025/12/20
/// 图书页面展示数据 VO
class BookPageVO extends Equatable {
  // Book 基本信息
  final String id;
  final String title;
  final String summary;
  final String number;
  final DateTime? releaseDate;
  final List<String> tags;
  final List<Author> authors;
  final int pagesCount;
  final BookMediaType mediaType;
  final ReadProgress? readProgress;
  final bool oneshot;
  final String seriesTitle;
  final String size;
  final String url;
  final DateTime created;
  final DateTime lastModified;

  // Series 信息
  final String? seriesId;
  final SeriesInfoRowVO? seriesInfo;
  final String? seriesPublisher;
  final List<String>? seriesGenres;

  const BookPageVO({
    required this.id,
    required this.title,
    required this.summary,
    required this.number,
    this.releaseDate,
    required this.tags,
    required this.authors,
    required this.pagesCount,
    required this.mediaType,
    this.readProgress,
    required this.oneshot,
    required this.seriesTitle,
    required this.size,
    required this.url,
    required this.created,
    required this.lastModified,
    this.seriesId,
    this.seriesInfo,
    this.seriesPublisher,
    this.seriesGenres,
  });

  /// 从 Book 和 Series 创建 VO
  factory BookPageVO.fromBookAndSeries(Book? book, Series? series) {
    return BookPageVO(
      id: book?.id ?? '',
      title: book?.displayTitle ?? series?.name ?? '',
      summary: book?.metadata.summary ?? series?.metadata.summary ?? '',
      number: book?.metadata.number ?? '',
      releaseDate: book?.metadata.releaseDate,
      tags: book?.metadata.tags ?? series?.metadata.tags ?? [],
      authors: book?.metadata.authors ?? series?.booksMetadata.authors ?? [],
      pagesCount: book?.media.pagesCount ?? 0,
      mediaType: book?.media.mediaType ?? BookMediaType.unknown,
      readProgress: book?.readProgress,
      oneshot: book?.oneshot ?? series?.oneshot ?? false,
      seriesTitle: book?.seriesTitle ?? series?.name ?? '',
      size: book?.size ?? '',
      url: book?.url ?? series?.url ?? '',
      created: book?.created ?? series?.created ?? DateTime.now(),
      lastModified: book?.lastModified ?? series?.lastModified ?? DateTime.now(),
      seriesId: book?.seriesId ?? series?.id,
      seriesInfo: series != null ? SeriesInfoRowVO.fromSeries(series) : null,
      seriesPublisher: series?.metadata.publisher,
      seriesGenres: series?.metadata.genres,
    );
  }

  /// 获取封面 URL
  String getThumbnailUrl() {
    final baseUrl = GlobalConstant.instance.loginInfo?.baseUrl ?? '';
    if (id.isNotEmpty) return '$baseUrl/api/v1/books/$id/thumbnail';
    return GlobalConstant.instance.getSeriesThumbnailUrl(seriesId!) ?? '';
  }

  @override
  List<Object?> get props => [
        id,
        title,
        summary,
        number,
        releaseDate,
        tags,
        authors,
        pagesCount,
        mediaType,
        readProgress,
        oneshot,
        seriesTitle,
        size,
        url,
        created,
        lastModified,
        seriesId,
        seriesInfo,
        seriesPublisher,
        seriesGenres,
      ];
}

