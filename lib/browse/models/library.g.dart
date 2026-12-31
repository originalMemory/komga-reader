// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Library _$LibraryFromJson(Map<String, dynamic> json) => Library(
  analyzeDimensions: json['analyzeDimensions'] as bool,
  convertToCbz: json['convertToCbz'] as bool,
  emptyTrashAfterScan: json['emptyTrashAfterScan'] as bool,
  hashFiles: json['hashFiles'] as bool,
  hashKoreader: json['hashKoreader'] as bool,
  hashPages: json['hashPages'] as bool,
  id: json['id'] as String,
  importBarcodeIsbn: json['importBarcodeIsbn'] as bool,
  importComicInfoBook: json['importComicInfoBook'] as bool,
  importComicInfoCollection: json['importComicInfoCollection'] as bool,
  importComicInfoReadList: json['importComicInfoReadList'] as bool,
  importComicInfoSeries: json['importComicInfoSeries'] as bool,
  importComicInfoSeriesAppendVolume:
      json['importComicInfoSeriesAppendVolume'] as bool,
  importEpubBook: json['importEpubBook'] as bool,
  importEpubSeries: json['importEpubSeries'] as bool,
  importLocalArtwork: json['importLocalArtwork'] as bool,
  importMylarSeries: json['importMylarSeries'] as bool,
  name: json['name'] as String,
  oneshotsDirectory: json['oneshotsDirectory'] as String,
  repairExtensions: json['repairExtensions'] as bool,
  root: json['root'] as String,
  scanCbx: json['scanCbx'] as bool,
  scanDirectoryExclusions: (json['scanDirectoryExclusions'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  scanEpub: json['scanEpub'] as bool,
  scanForceModifiedTime: json['scanForceModifiedTime'] as bool,
  scanInterval: $enumDecode(_$ScanIntervalEnumMap, json['scanInterval']),
  scanOnStartup: json['scanOnStartup'] as bool,
  scanPdf: json['scanPdf'] as bool,
  seriesCover: $enumDecode(_$SeriesCoverEnumMap, json['seriesCover']),
  unavailable: json['unavailable'] as bool,
);

Map<String, dynamic> _$LibraryToJson(Library instance) => <String, dynamic>{
  'analyzeDimensions': instance.analyzeDimensions,
  'convertToCbz': instance.convertToCbz,
  'emptyTrashAfterScan': instance.emptyTrashAfterScan,
  'hashFiles': instance.hashFiles,
  'hashKoreader': instance.hashKoreader,
  'hashPages': instance.hashPages,
  'id': instance.id,
  'importBarcodeIsbn': instance.importBarcodeIsbn,
  'importComicInfoBook': instance.importComicInfoBook,
  'importComicInfoCollection': instance.importComicInfoCollection,
  'importComicInfoReadList': instance.importComicInfoReadList,
  'importComicInfoSeries': instance.importComicInfoSeries,
  'importComicInfoSeriesAppendVolume':
      instance.importComicInfoSeriesAppendVolume,
  'importEpubBook': instance.importEpubBook,
  'importEpubSeries': instance.importEpubSeries,
  'importLocalArtwork': instance.importLocalArtwork,
  'importMylarSeries': instance.importMylarSeries,
  'name': instance.name,
  'oneshotsDirectory': instance.oneshotsDirectory,
  'repairExtensions': instance.repairExtensions,
  'root': instance.root,
  'scanCbx': instance.scanCbx,
  'scanDirectoryExclusions': instance.scanDirectoryExclusions,
  'scanEpub': instance.scanEpub,
  'scanForceModifiedTime': instance.scanForceModifiedTime,
  'scanInterval': _$ScanIntervalEnumMap[instance.scanInterval]!,
  'scanOnStartup': instance.scanOnStartup,
  'scanPdf': instance.scanPdf,
  'seriesCover': _$SeriesCoverEnumMap[instance.seriesCover]!,
  'unavailable': instance.unavailable,
};

const _$ScanIntervalEnumMap = {
  ScanInterval.disabled: 'DISABLED',
  ScanInterval.hourly: 'HOURLY',
  ScanInterval.every6H: 'EVERY_6H',
  ScanInterval.every12H: 'EVERY_12H',
  ScanInterval.daily: 'DAILY',
  ScanInterval.weekly: 'WEEKLY',
};

const _$SeriesCoverEnumMap = {
  SeriesCover.first: 'FIRST',
  SeriesCover.firstUnreadOrFirst: 'FIRST_UNREAD_OR_FIRST',
  SeriesCover.firstUnreadOrLast: 'FIRST_UNREAD_OR_LAST',
  SeriesCover.last: 'LAST',
};
