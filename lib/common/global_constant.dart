import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/read/views/flip/enums.dart';
import 'package:komga_reader/user/models/komga_login_info.dart';
import 'package:komga_reader/user/models/komga_user.dart';
import 'package:komga_reader/browse/models/library.dart';
import 'package:komga_reader/read/models/novel_read_config.dart';

export 'package:komga_reader/common/ui/book_theme.dart';

/// @author illusion
/// @createdOn 2021/03/06

enum EpubBackground { builtIn, solid, image }

typedef EpubPaper = ({
  EpubBackground mode,
  BookTheme theme,
  bool shared,
  int color,
  int? image,
  bool contain,
  double opacity,
});

enum GlassBlur {
  off('关闭', 0),
  low('弱', .5),
  standard('标准', 1),
  high('强', 1.5);

  final String label;
  final double factor;
  const GlassBlur(this.label, this.factor);
}

enum TapLayout { normal, reversed, forward }

enum MangaReadMode { online, local }

enum EpubDisplayMode {
  textExtraction('文字提取'),
  nativeWebBasic('原生网页');

  final String label;
  const EpubDisplayMode(this.label);
}

class GlobalConstant {
  GlobalConstant._internal();

  static final GlobalConstant _singleton = GlobalConstant._internal();

  static GlobalConstant get instance => _singleton;

  // region 全局记录

  int get minimumReadingSeconds => (commonBox.get('minimumReadingSeconds', defaultValue: 5) as int).clamp(0, 60);
  set minimumReadingSeconds(int value) => commonBox.put('minimumReadingSeconds', value.clamp(0, 60));

  // 本机窗口偏好不随跨设备备份迁移。
  bool get rememberLocalProgress => commonBox.get('rememberLocalProgress', defaultValue: true) as bool;
  set rememberLocalProgress(bool value) => commonBox.put('rememberLocalProgress', value);

  bool get separateReader => commonBox.get('separateReader', defaultValue: false) as bool;
  set separateReader(bool value) => commonBox.put('separateReader', value);

  bool get rememberReaderMaximized => commonBox.get('rememberReaderMaximized', defaultValue: true) as bool;
  set rememberReaderMaximized(bool value) => commonBox.put('rememberReaderMaximized', value);

  bool? get readerMaximized => commonBox.get('readerMaximized') as bool?;
  set readerMaximized(bool value) => commonBox.put('readerMaximized', value);

  static const homeRecommendationsKey = 'homeRecommendations';

  static const _userKey = 'user';
  static const _loginInfoKey = 'loginInfo';
  static const _epubDisplayModeKey = 'epubDisplayMode';
  static const _autoOpenLastBookKey = 'autoOpenLastBook';
  static const _mangaReadKey = 'mangaReadMode';
  static const _mangaFlipKey = 'mangaFlipType';
  static const _mangaPageKey = 'mangaPageMode';
  static const defaultStripWidth = 800;
  static const mangaNightKey = 'mangaFixedNightMode';
  static const _textStyleKey = 'epubTextStyle';
  static const _webStyleKey = 'epubWebStyle';
  static const _textMarginsKey = 'epubTextMargins';
  static const _flipKey = 'readerFlipType';
  static const _missingThumbnailUrlsKey = 'missingThumbnailUrls';

  late Box commonBox;

  Future<void> setup() async {
    commonBox = await Hive.openBox('preferences');
  }

  static const _login = MethodChannel('komga/login');
  static const _cookie = 'rememberMeCookie';
  Map<String, String>? _sessions;
  late String _folder;

  // 在启动网络请求前恢复凭据。迁移成功后压缩 Hive，清除旧记录。
  Future<void> restoreMacLogin(String folder) async {
    _folder = folder;
    _sessions = (await _login.invokeMapMethod<String, String>('read', {'folder': folder}))!;
    final legacy = [
      if (commonBox.containsKey(_cookie)) _cookie,
    ];
    if (legacy.isEmpty) return;
    for (final key in legacy) {
      if (!_sessions!.containsKey(key)) await saveSession(key, commonBox.get(key) as String);
    }
    await commonBox.deleteAll(legacy);
    await commonBox.compact();
  }

  String? session(String key) => _sessions == null ? commonBox.get(key) as String? : _sessions![key];
  String? get rememberMeCookie => session(_cookie);
  Future<void> saveCookie(String? value) => saveSession(_cookie, value);

  Future<void> saveSession(String key, String? value) async {
    final sessions = _sessions;
    if (sessions == null) return value == null ? commonBox.delete(key) : commonBox.put(key, value);
    await _login.invokeMethod<void>('set', {'folder': _folder, 'key': key, 'value': value});
    if (value == null) {
      sessions.remove(key);
    } else {
      sessions[key] = value;
    }
  }

  Future<void> clearPreferences() async {
    if (_sessions != null) {
      await _login.invokeMethod<void>('clear', {'folder': _folder});
      _sessions!.clear();
    }
    await commonBox.clear();
  }

  // Hive 从磁盘读出的 Map 不保留泛型参数。
  Map<String, dynamic>? _json(String key) => (commonBox.get(key) as Map?)?.cast<String, dynamic>();

  void _saveJson(String key, Map<String, dynamic>? value) {
    if (value == null) {
      commonBox.delete(key);
    } else {
      commonBox.put(key, value);
    }
  }

  KomgaUser? get komgaUser {
    final data = _json(_userKey);
    return data == null ? null : KomgaUser.fromJson(data);
  }

  set komgaUser(KomgaUser? value) => _saveJson(_userKey, value?.toJson());

  KomgaLoginInfo? get loginInfo {
    final data = _json(_loginInfoKey);
    return data == null ? null : KomgaLoginInfo.fromJson(data);
  }

  set loginInfo(KomgaLoginInfo? value) => _saveJson(_loginInfoKey, value?.toJson());

  bool get isLogin => commonBox.containsKey(_loginInfoKey);
  String get baseUrl => loginInfo?.baseUrl ?? '';
  String get accountKey => const Uuid().v5(Namespace.url.value, '$baseUrl#${komgaUser?.id}');

  // 沿用已配置的 EPUB 映射，漫画共用同一份目录设置。
  String get _bookPathKey => 'epubPathMappings/$accountKey';
  Map<String, String> get bookPathMappings => Map<String, String>.from(_json(_bookPathKey) ?? const {});
  set bookPathMappings(Map<String, String> mappings) => commonBox.put(_bookPathKey, mappings);

  // endregion

  // region 阅读背景样式

  static const _glassBlurKey = 'glassBlur';
  late final glassBlurListenable = commonBox.listenable(keys: [_glassBlurKey]);
  GlassBlur get glassBlur => GlassBlur.values.asNameMap()[commonBox.get(_glassBlurKey)] ?? GlassBlur.standard;
  set glassBlur(GlassBlur value) => commonBox.put(_glassBlurKey, value.name);

  static const _bookThemeKey = 'bookTheme';
  BookTheme get bookTheme => _theme(_bookThemeKey) ?? BookTheme.jade;
  set bookTheme(BookTheme value) => commonBox.put(_bookThemeKey, value.name);

  static const _paperKeys = ['readerPaperDay', 'readerPaperNight'];
  static const sharePaperEnabledKey = 'shareReaderPaper';
  static const sharedPaperKey = 'readerPaperShared';
  static const _paperSources = [..._paperKeys, sharedPaperKey];
  String paperKey(bool dark) => _paperKeys[dark ? 1 : 0];
  bool get sharePaper => commonBox.get(sharePaperEnabledKey, defaultValue: false) as bool;
  String paperSourceKey(bool dark) => sharePaper ? sharedPaperKey : paperKey(dark);

  Future<void> setSharePaper(bool enabled, {required bool dark}) {
    // 首次开启沿用当前图片，保留独立配置。再次开启恢复上次共用的选择。
    if (!enabled || commonBox.containsKey('${sharedPaperKey}Mode')) return commonBox.put(sharePaperEnabledKey, enabled);
    final paper = epubPaper(dark);
    return commonBox.putAll({
      '${sharedPaperKey}Mode': paper.mode.name,
      '${sharedPaperKey}Theme': themeChoice('${paperSourceKey(dark)}Theme'),
      '${sharedPaperKey}Color': epubPaper(false).color,
      '${sharedPaperKey}Contain': paper.contain,
      if (paper.image != null) '${sharedPaperKey}Image': paper.image,
      sharePaperEnabledKey: true,
    });
  }

  bool usesPaperImage(int id) => _paperSources.any((key) => commonBox.get('${key}Image') == id);

  static const paperMotionKey = 'readerPaperMotion';
  bool get paperMotion => commonBox.get(paperMotionKey, defaultValue: false) as bool;
  set paperMotion(bool value) => commonBox.put(paperMotionKey, value);

  static const frameThemeKey = 'epubFrameTheme';
  BookTheme? _theme(String key) => BookTheme.values.asNameMap()[commonBox.get(key)];
  String themeChoice(String key) => _theme(key)?.name ?? '';
  BookTheme _resolveTheme(String key) => _theme(key) ?? bookTheme;

  BookTheme get activeFrame => _resolveTheme(frameThemeKey);

  double paperOpacity(bool dark) => commonBox.get(paperKey(dark), defaultValue: dark ? .40 : .32) as double;

  EpubPaper epubPaper(bool dark, {bool manga = false}) {
    final shared = !manga && sharePaper;
    final key = shared ? sharedPaperKey : paperKey(dark);
    var mode = manga
        ? EpubBackground.builtIn
        : EpubBackground.values.asNameMap()[commonBox.get('${key}Mode')] ?? EpubBackground.builtIn;
    // 自选图片只保存在本机，跨设备恢复设置后可能没有对应图片。
    final image = commonBox.get('${key}Image') as int?;
    if (mode == EpubBackground.image && image == null) mode = EpubBackground.builtIn;
    return (
      mode: mode,
      theme: !manga && mode == EpubBackground.builtIn ? _resolveTheme('${key}Theme') : bookTheme,
      shared: shared,
      color: commonBox.get('${key}Color', defaultValue: dark && !shared ? 0x14232e : 0xf5f1e5) as int,
      image: image,
      contain: commonBox.get('${key}Contain', defaultValue: false) as bool,
      opacity: mode == EpubBackground.image
          ? commonBox.get('${paperKey(dark)}ImageOpacity', defaultValue: dark ? .40 : .32) as double
          : paperOpacity(dark),
    );
  }

  EpubReaderUiSettings get epubReaderUiSettings => EpubReaderUiSettings.fromJson(_json(_textStyleKey) ?? const {});

  set epubReaderUiSettings(EpubReaderUiSettings value) {
    commonBox.put(_textStyleKey, value.toJson());
    EventUtil.fire(const NovelReadConfigChangedEvent());
  }

  EpubWebStyle epubPageStyle({required bool web}) =>
      EpubWebStyle.fromJson(_json(web ? _webStyleKey : _textMarginsKey) ?? const {});

  void setEpubPageStyle(EpubWebStyle value, {required bool web}) {
    commonBox.put(web ? _webStyleKey : _textMarginsKey, value.toJson());
    EventUtil.fire(const NovelReadConfigChangedEvent());
  }

  FlipAnimType _flipType(String key) => FlipAnimType.values.asNameMap()[commonBox.get(key)] ?? FlipAnimType.simulation;

  FlipAnimType get flipType => _flipType(_flipKey);

  void setFlipType(FlipAnimType value) {
    commonBox.put(_flipKey, value.name);
    EventUtil.fire(const NovelReadConfigChangedEvent());
  }

  // endregion

  // region 阅读模式

  late final mangaReadModeListenable = commonBox.listenable(keys: [_mangaReadKey]);
  MangaReadMode get mangaReadMode => MangaReadMode.values.asNameMap()[commonBox.get(_mangaReadKey)] ?? MangaReadMode.online;
  set mangaReadMode(MangaReadMode value) => commonBox.put(_mangaReadKey, value.name);

  String epubModeKey(String id) => 'epubMode/$accountKey/$id';

  EpubDisplayMode epubModeFor(String? id) =>
      id == null ? epubDisplayMode : EpubDisplayMode.values.asNameMap()[commonBox.get(epubModeKey(id))] ?? epubDisplayMode;

  late final epubDisplayModeListenable = commonBox.listenable(keys: [_epubDisplayModeKey]);

  EpubDisplayMode get epubDisplayMode =>
      EpubDisplayMode.values.asNameMap()[commonBox.get(_epubDisplayModeKey)] ??
      (isDesktop ? EpubDisplayMode.nativeWebBasic : EpubDisplayMode.textExtraction);

  set epubDisplayMode(EpubDisplayMode value) => commonBox.put(_epubDisplayModeKey, value.name);

  // endregion

  FlipAnimType get mangaFlipType => _flipType(_mangaFlipKey);
  set mangaFlipType(FlipAnimType value) => commonBox.put(_mangaFlipKey, value.name);

  PageMode get mangaPageMode => PageMode.values.asNameMap()[commonBox.get(_mangaPageKey)] ?? PageMode.single;
  set mangaPageMode(PageMode value) => commonBox.put(_mangaPageKey, value.name);

  bool get keepScreenOn => commonBox.get('keepScreenOn') == true;
  set keepScreenOn(bool value) => commonBox.put('keepScreenOn', value);

  TapLayout get tapLayout => TapLayout.values.asNameMap()[commonBox.get('tapLayout')] ?? TapLayout.normal;
  set tapLayout(TapLayout value) => commonBox.put('tapLayout', value.name);

  // 阅读宽度跟随本机窗口使用，不跨设备同步。0 表示始终铺满窗口。
  int get mangaStripWidth => commonBox.get('mangaStripWidth', defaultValue: defaultStripWidth) as int;
  set mangaStripWidth(int value) => commonBox.put('mangaStripWidth', value);

  bool get mangaFixedNightMode => commonBox.get(mangaNightKey, defaultValue: false);
  set mangaFixedNightMode(bool value) => commonBox.put(mangaNightKey, value);

  List<Library> libraries = [];

  // region 自动打开上次阅读的图书

  bool get autoOpenLastBook => commonBox.get(_autoOpenLastBookKey, defaultValue: false) as bool;

  set autoOpenLastBook(bool value) => commonBox.put(_autoOpenLastBookKey, value);

  // endregion

  static const _readers = ['epub', 'manga'];
  // 仅备份可跨设备的阅读设置，账号、路径和自选图片留在本机。
  static final _readerOptions = <String, Object Function(dynamic)>{
    'keepScreenOn': (v) => v as bool,
    'tapLayout': (v) => v as String,
    'minimumReadingSeconds': (v) => (v as num).toInt().clamp(0, 60),
    _textStyleKey: (v) => EpubReaderUiSettings.fromJson(v).toJson(),
    for (final key in [_textMarginsKey, _webStyleKey]) key: (v) => EpubWebStyle.fromJson(v).toJson(),
    for (final key in [
      _epubDisplayModeKey,
      _bookThemeKey,
      _glassBlurKey,
      frameThemeKey,
      _flipKey,
      _mangaReadKey,
      _mangaFlipKey,
      _mangaPageKey,
      for (final source in _paperSources) ...['${source}Theme', '${source}Mode'],
    ])
      key: (v) => v as String,
    for (final key in [_autoOpenLastBookKey, paperMotionKey, sharePaperEnabledKey, 'rememberReaderMaximized', mangaNightKey])
      key: (v) => v as bool,
    for (final key in _paperSources) ...{
      '${key}Color': (v) => (v as int) & 0xffffff,
      '${key}Contain': (v) => v as bool,
    },
    for (final key in _paperKeys)
      for (final opacity in [key, '${key}ImageOpacity']) opacity: (v) => (v as num).toDouble().clamp(0.0, 1.0),
    for (final reader in _readers) ...{
      for (final key in [
        'jump',
        'confirm',
        'random',
        'askCollection',
        'askReadList',
        for (final source in NextBookSource.values) source.name,
      ])
        '$reader.end.$key': (v) => v as bool,
      '$reader.end.priority': (v) => List<String>.from(v as List),
    },
  };

  String endFilterKey(String reader, String libraryId) =>
      '$reader.end.filteredLibraries:$baseUrl:${komgaUser?.id ?? 'anonymous'}:$libraryId';

  Iterable<String> _filterKeys(String reader) {
    final prefix = endFilterKey(reader, '');
    return commonBox.keys.whereType<String>().where((key) => key.startsWith(prefix));
  }

  Map<String, dynamic> exportReadingSettings() => {
    for (final key in _readerOptions.keys)
      if (key == _epubDisplayModeKey)
        key: epubDisplayMode.name
      else if (commonBox.containsKey(key))
        key: commonBox.get(key),
    for (final reader in _readers)
      '$reader.end.filteredLibraries': [
        for (final key in _filterKeys(reader))
          if (commonBox.get(key) == true) key.substring(endFilterKey(reader, '').length),
      ],
  };

  Future<void> restoreReadingSettings(Map<String, dynamic> data) async {
    final settings = <String, dynamic>{
      for (final option in _readerOptions.entries)
        if (data.containsKey(option.key)) option.key: option.value(data[option.key]),
      for (final reader in _readers)
        for (final id in data['$reader.end.filteredLibraries'] ?? const []) endFilterKey(reader, id): true,
    };
    final keys = [..._readerOptions.keys, for (final reader in _readers) ..._filterKeys(reader)];
    await commonBox.putAll(settings);
    await commonBox.deleteAll(keys.where((key) => !settings.containsKey(key)));
  }

  // region 工具方法

  /// 获取系列封面图 URL
  String? getSeriesThumbnailUrl(String seriesId) {
    final baseUrl = loginInfo?.baseUrl;
    if (baseUrl == null || baseUrl.isEmpty) {
      return null;
    }
    return '$baseUrl/api/v1/series/$seriesId/thumbnail';
  }

  // endregion

  // region 滚动加载阈值

  /// 滚动加载更多的阈值（像素），当距离底部小于此值时自动加载
  static const double scrollLoadMoreThreshold = 300.0;

  // endregion

  final failedThumbnailUrls = <String>{};

  List<String> get _missingThumbnailUrls =>
      (commonBox.get(_missingThumbnailUrlsKey, defaultValue: const <String>[]) as List).cast<String>();

  bool isThumbnailMissing(String url) => _missingThumbnailUrls.contains(url);

  Future<void> markThumbnailMissing(String url) async {
    final urls = _missingThumbnailUrls;
    if (!urls.contains(url)) await commonBox.put(_missingThumbnailUrlsKey, [...urls, url]);
  }

  Future<void> clearThumbnailFailure(String url) async {
    failedThumbnailUrls.remove(url);
    final urls = _missingThumbnailUrls;
    if (urls.contains(url)) await commonBox.put(_missingThumbnailUrlsKey, [...urls]..remove(url));
  }

  static const defaultThumbnailUrl = 'assets/default_thumb.jpg';
}
