import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';

part 'library.g.dart';

/// @author wuhb
/// @createdOn 2025/11/15
@JsonSerializable()
class Library extends Equatable {
  final bool analyzeDimensions;
  final bool convertToCbz;
  final bool emptyTrashAfterScan;
  final bool hashFiles;
  final bool hashKoreader;
  final bool hashPages;
  final String id;
  final bool importBarcodeIsbn;
  final bool importComicInfoBook;
  final bool importComicInfoCollection;
  final bool importComicInfoReadList;
  final bool importComicInfoSeries;
  final bool importComicInfoSeriesAppendVolume;
  final bool importEpubBook;
  final bool importEpubSeries;
  final bool importLocalArtwork;
  final bool importMylarSeries;
  final String name;
  final String oneshotsDirectory;
  final bool repairExtensions;
  final String root;
  final bool scanCbx;
  final List<String> scanDirectoryExclusions;
  final bool scanEpub;
  final bool scanForceModifiedTime;
  final ScanInterval scanInterval;
  final bool scanOnStartup;
  final bool scanPdf;
  final SeriesCover seriesCover;
  final bool unavailable;

  const Library({
    required this.analyzeDimensions,
    required this.convertToCbz,
    required this.emptyTrashAfterScan,
    required this.hashFiles,
    required this.hashKoreader,
    required this.hashPages,
    required this.id,
    required this.importBarcodeIsbn,
    required this.importComicInfoBook,
    required this.importComicInfoCollection,
    required this.importComicInfoReadList,
    required this.importComicInfoSeries,
    required this.importComicInfoSeriesAppendVolume,
    required this.importEpubBook,
    required this.importEpubSeries,
    required this.importLocalArtwork,
    required this.importMylarSeries,
    required this.name,
    required this.oneshotsDirectory,
    required this.repairExtensions,
    required this.root,
    required this.scanCbx,
    required this.scanDirectoryExclusions,
    required this.scanEpub,
    required this.scanForceModifiedTime,
    required this.scanInterval,
    required this.scanOnStartup,
    required this.scanPdf,
    required this.seriesCover,
    required this.unavailable,
  });

  factory Library.fromJson(Map<String, dynamic> json) => _$LibraryFromJson(json);

  Map<String, dynamic> toJson() => _$LibraryToJson(this);

  @override
  List<Object?> get props => [
        analyzeDimensions,
        convertToCbz,
        emptyTrashAfterScan,
        hashFiles,
        hashKoreader,
        hashPages,
        id,
        importBarcodeIsbn,
        importComicInfoBook,
        importComicInfoCollection,
        importComicInfoReadList,
        importComicInfoSeries,
        importComicInfoSeriesAppendVolume,
        importEpubBook,
        importEpubSeries,
        importLocalArtwork,
        importMylarSeries,
        name,
        oneshotsDirectory,
        repairExtensions,
        root,
        scanCbx,
        scanDirectoryExclusions,
        scanEpub,
        scanForceModifiedTime,
        scanInterval,
        scanOnStartup,
        scanPdf,
        seriesCover,
        unavailable,
      ];
}

@JsonEnum(valueField: 'value')
enum ScanInterval {
  disabled('DISABLED'),
  hourly('HOURLY'),
  every6H('EVERY_6H'),
  every12H('EVERY_12H'),
  daily('DAILY'),
  weekly('WEEKLY');

  final String value;

  const ScanInterval(this.value);
}

@JsonEnum(valueField: 'value')
enum SeriesCover {
  first('FIRST'),
  firstUnreadOrFirst('FIRST_UNREAD_OR_FIRST'),
  firstUnreadOrLast('FIRST_UNREAD_OR_LAST'),
  last('LAST');

  final String value;

  const SeriesCover(this.value);
}
