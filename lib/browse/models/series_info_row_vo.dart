import 'package:equatable/equatable.dart';
import 'package:komga_reader/browse/models/series.dart';

/// @author wuhb
/// @createdOn 2025/12/20
/// 系列信息行展示数据 VO
class SeriesInfoRowVO extends Equatable {
  final String id;
  final bool statusLock;
  final bool oneshot;
  final String libraryId;
  final SeriesStatus status;
  final String readingInfo;

  const SeriesInfoRowVO({
    required this.id,
    required this.statusLock,
    required this.oneshot,
    required this.libraryId,
    required this.status,
    required this.readingInfo,
  });

  /// 从 Series 创建 VO
  factory SeriesInfoRowVO.fromSeries(Series series) {
    final meta = series.metadata;
    return SeriesInfoRowVO(
      id: series.id,
      statusLock: meta.statusLock,
      oneshot: series.oneshot,
      libraryId: series.libraryId,
      status: meta.status,
      readingInfo: [
        if (meta.language.isNotEmpty) Language.fromValue(meta.language)?.name() ?? meta.language,
        if (meta.ageRating != null) '${meta.ageRating}+',
        if (meta.readingDirection != ReadingDirection.unknown) meta.readingDirection.name(),
      ].join(' · '),
    );
  }

  @override
  List<Object?> get props => [id, statusLock, oneshot, libraryId, status, readingInfo];
}

