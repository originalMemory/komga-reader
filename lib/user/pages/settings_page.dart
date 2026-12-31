import 'dart:io';

import 'package:extended_image/extended_image.dart' show clearDiskCachedImages;
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/pages/epub_reader_ui_settings_drawer.dart';
import 'package:komga_reader/read/views/reader_font_panel.dart';
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kDebugMode, compute;
import 'package:komga_reader/user/reading_backup.dart';
import 'package:komga_reader/user/views/book_mapping_dialog.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:material_ui/material_ui.dart';
import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/global_constant.dart' show GlobalConstant, BookTheme, GlassBlur;
import 'package:komga_reader/common/ui/reader_theme.dart';
import 'package:komga_reader/common/ui/reader_mode_selector.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/user/cubits/login_service.dart';
import 'package:komga_reader/common/file_utils.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/ui/confirm_action.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends PageState<SettingsPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late final _buildInfo = rootBundle.loadString('pubspec.yaml');

  void _applyTheme() {
    final style = GlobalConstant.instance.bookTheme;
    AdaptiveTheme.of(context).setTheme(
      light: readerTheme(Brightness.light, style),
      dark: readerTheme(Brightness.dark, style),
    );
  }

  void _handleLogout() async {
    try {
      await ReaderWindow.close();
      await LoginService.logout();
      if (!mounted) return;
      context.go(Routes.login);
    } catch (_) {
      SmartDialog.showNotify(msg: '退出登录失败', notifyType: NotifyType.error);
    }
  }

  Future<T> _withLoading<T>(bool show, String message, Future<T> Function() task) async {
    if (!show) return task();
    SmartDialog.showLoading(msg: message);
    try {
      return await task();
    } finally {
      await SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  Future<void> _exportBackup() async {
    try {
      final backup = await ReadingBackup.collect(AdaptiveTheme.of(context).mode);
      final bytes = await _withLoading(backup.isLarge, '正在打包阅读数据', backup.encode);
      final time = DateTime.now().toIso8601String().split('.').first.replaceAll(RegExp('[-:]'), '').replaceFirst('T', '_');
      final uri = await FilePicker.saveFile(
        dialogTitle: '导出阅读数据',
        fileName: 'KomgaReader_$time.zip',
        bytes: bytes,
        mimeType: 'application/zip',
        windowsOptions: const WindowsOptions(saveExtensions: ['zip']),
      );
      if (uri != null) SmartDialog.showNotify(msg: '阅读数据已导出', notifyType: NotifyType.success);
    } catch (e) {
      if (kDebugMode) debugPrint('导出失败 $e');
      SmartDialog.showNotify(msg: '导出阅读数据失败', notifyType: NotifyType.error);
    }
  }

  Widget _backupSummary(ReadingBackup backup) {
    final colors = colorScheme;
    Widget count(String label, int value) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(color: colors.primaryContainer.withValues(alpha: .48), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('$value', style: TextStyle(color: colors.primary, fontSize: 22, fontWeight: FontWeight.w700, height: 1.2)),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, height: 1.4)),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('备份时间  ${backup.exportedAt.toString().substring(0, 16)}', style: const TextStyle(fontSize: 14)),
        const SizedBox(height: 12),
        Row(
          spacing: 8,
          children: [
            count('图书', backup.books.length),
            count('书签与划线', backup.bookmarks.length),
            count('阅读记录', backup.records.length),
          ],
        ),
      ],
    );
  }

  Future<void> _importBackup() async {
    try {
      final files = await FilePicker.pickFiles(dialogTitle: '选择阅读备份', type: FileType.custom, allowedExtensions: ['zip']);
      if (files.isEmpty) return;
      final file = files.single;
      final backup = await _withLoading(
        (await file.length() ?? 0) >= 768 * 1024,
        '正在读取备份',
        () async => compute(ReadingBackup.decode, await file.readAsBytes()),
      );
      if (!mounted) return;
      final confirmed = await confirmAction(
        context,
        title: '导入阅读数据',
        summary: _backupSummary(backup),
        message: '只补充缺失的图书、书签和阅读记录，恢复阅读设置和主题。开启同步后，同一条数据以远端为准。',
        action: '确认导入',
      );
      if (!confirmed || !mounted) return;
      await _withLoading(backup.isLarge, '正在合并阅读数据', backup.restore);
      if (!mounted) return;
      _applyTheme();
      AdaptiveTheme.of(context).setThemeMode(backup.theme);
      setState(() {});
      SmartDialog.showNotify(msg: '阅读数据已导入', notifyType: NotifyType.success);
    } catch (e) {
      if (kDebugMode) debugPrint('导入失败 $e');
      SmartDialog.showNotify(msg: '导入失败，请检查备份文件', notifyType: NotifyType.error);
    }
  }

  Future<void> _registerBookTypes() async {
    try {
      if (Platform.isWindows) {
        await const MethodChannel('komga/window').invokeMethod<void>('registerEpub');
      } else if (Platform.isLinux) {
        final env = Platform.environment;
        final data = env['XDG_DATA_HOME'] ?? '${env['HOME']}/.local/share';
        final apps = await Directory('$data/applications').create(recursive: true);
        final exe = Platform.resolvedExecutable;
        if (exe.contains(RegExp(r'["\\$`\r\n]'))) throw const FormatException('应用路径包含特殊字符');
        await File('${apps.path}/com.xuanniao.komgareader.desktop').writeAsString(
          '[Desktop Entry]\nType=Application\nName=Komga Reader\nName[zh]=Komga阅读\nExec="${exe.replaceAll('%', '%%')}" %f\n'
          'MimeType=application/epub+zip;application/vnd.comicbook+zip;application/x-cbz;application/zip;\n',
        );
        final result = await Process.run('update-desktop-database', [apps.path]);
        if (result.exitCode != 0) throw StateError(result.stderr.toString());
      }
      SmartDialog.showToast('已注册 EPUB、CBZ 和 ZIP 打开方式');
    } catch (e) {
      if (kDebugMode) debugPrint('注册图书打开方式失败: $e');
      SmartDialog.showNotify(msg: '注册图书打开方式失败', notifyType: NotifyType.error);
    }
  }

  Future<StorageUsage?>? _usage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      _usage = null;
    } else if (_usage == null) {
      // 避开最长 1 秒的换景和快速改选时的 95 毫秒收尾。
      final delay = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 1100);
      late final Future<StorageUsage?> pending;
      pending = Future<StorageUsage?>.delayed(delay, () {
        // 切走、重新进入或手动刷新后，旧请求无需再扫描目录。
        if (!mounted || _usage != pending) return null;
        return FileUtils.storageUsage();
      });
      _usage = pending;
    }
  }

  void _refreshStorage() {
    if (!mounted) return;
    setState(() {
      _usage = FileUtils.storageUsage();
    });
  }

  Future<void> _handleClearCache() async {
    final confirmed = await confirmAction(
      context,
      title: '清除缓存',
      message: '仅清除网络图片缓存。已下载的图书、离线索引、字体和背景都会保留。',
      action: '清除',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    SmartDialog.showLoading(msg: '清除中...');
    try {
      if (!await clearDiskCachedImages()) throw const FileSystemException('无法清除图片缓存');
      _refreshStorage();
      SmartDialog.showNotify(msg: '缓存已清除', notifyType: NotifyType.success);
    } catch (_) {
      SmartDialog.showNotify(msg: '清除缓存失败', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  Future<void> _handleClearAllData() async {
    final confirmed = await confirmAction(
      context,
      title: '清除所有数据',
      message: '将删除下载图书、索引、导入字体、自定义背景、账号设置、阅读记录和书签。同一版本的账号共用下载目录，此操作不可恢复。',
      action: '清除',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    SmartDialog.showLoading(msg: '清除中...');
    try {
      await ReaderWindow.close();
      await LoginService.logout(clearAll: true);
      if (!mounted) return;
      _applyTheme();
      SmartDialog.showNotify(msg: '所有数据已清除', notifyType: NotifyType.success);
      context.go(Routes.login);
    } catch (_) {
      SmartDialog.showNotify(msg: '清除数据失败', notifyType: NotifyType.error);
    } finally {
      SmartDialog.dismiss(status: SmartStatus.loading);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = AdaptiveTheme.of(context);
    final global = GlobalConstant.instance;
    final user = global.komgaUser;
    final size = MediaQuery.sizeOf(context);
    final wide = isDesktop ? size.width >= 1190 : isTablet(size) && size.width >= 900;
    final account = _group('账号', Ornament.account, [
      if (user != null)
        ListTile(
          leading: const Icon(Icons.account_circle_outlined),
          title: Text(user.email, overflow: TextOverflow.ellipsis),
          subtitle: Text(['Komga', ...user.roles].join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: IconButton(
            tooltip: '退出 Komga 登录',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _handleLogout,
          ),
        ),
    ]);
    final preferences = _group('外观与阅读', Ornament.appearance, [
      _choice(
        Icons.palette_outlined,
        '明暗模式',
        SegmentedButton<AdaptiveThemeMode>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          segments: [
            ButtonSegment(
              value: AdaptiveThemeMode.light,
              icon: const Icon(Icons.light_mode_outlined, size: 17),
              label: const Text('日间'),
            ),
            ButtonSegment(
              value: AdaptiveThemeMode.dark,
              icon: const Icon(Icons.dark_mode_outlined, size: 17),
              label: const Text('夜间'),
            ),
            ButtonSegment(
              value: AdaptiveThemeMode.system,
              icon: const Icon(Icons.brightness_auto_outlined, size: 17),
              label: const Text('系统'),
              tooltip: '跟随系统外观',
            ),
          ],
          selected: {theme.mode},
          onSelectionChanged: (modes) => theme.setThemeMode(modes.single),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            const Row(children: [Icon(Icons.style_outlined), SizedBox(width: 16), Text('界面主题')]),
            LayoutBuilder(
              builder: (context, constraints) {
                final styles = BookTheme.values;
                final minWidth = 42 + MediaQuery.textScalerOf(context).scale(30);
                final columns = ((constraints.maxWidth + 10) / (minWidth + 10)).floor().clamp(1, styles.length);
                final rows = (styles.length / columns).ceil();
                final perRow = (styles.length / rows).ceil();
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final style in styles)
                      SizedBox(
                        width: (constraints.maxWidth - 10 * (perRow - 1)) / perRow,
                        child: _themeCard(style, global.bookTheme == style),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      if (global.bookTheme != BookTheme.plain) _choice(
        Icons.blur_on_rounded,
        '玻璃模糊',
        ValueListenableBuilder(
          valueListenable: global.glassBlurListenable,
          builder: (_, _, _) => SegmentedButton<GlassBlur>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            segments: [
              for (final blur in GlassBlur.values) ButtonSegment(value: blur, label: Text(blur.label)),
            ],
            selected: {global.glassBlur},
            onSelectionChanged: (values) => global.glassBlur = values.single,
          ),
        ),
      ),
      if (Platform.isWindows)
        _choice(
          Icons.open_in_new_rounded,
          '阅读窗口',
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            segments: const [
              ButtonSegment(value: false, label: Text('当前窗口')),
              ButtonSegment(value: true, label: Text('独立窗口（实验性）')),
            ],
            selected: {global.separateReader},
            onSelectionChanged: (values) async {
              if (!values.single) await ReaderWindow.close();
              if (mounted) setState(() => global.separateReader = values.single);
            },
          ),
        ),
      _choice(Icons.chrome_reader_mode_outlined, 'EPUB 模式', const ReaderModeSelector()),
      _choice(Icons.photo_library_outlined, '漫画模式', const ReaderModeSelector(manga: true)),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.timer_outlined),
              const SizedBox(width: 16),
              const Expanded(child: Text('最低阅读时长')),
              Text('${global.minimumReadingSeconds} 秒'),
            ]),
            Slider.adaptive(
              value: global.minimumReadingSeconds.toDouble(),
              min: 0,
              max: 60,
              divisions: 60,
              label: '${global.minimumReadingSeconds} 秒',
              onChanged: (value) => setState(() => global.minimumReadingSeconds = value.round()),
            ),
            Text('达到此时长或实际翻页后，记录足迹并上报进度；0 秒表示不过滤时长。',
                style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
      SwitchListTile(
        secondary: const Icon(Icons.auto_stories_outlined),
        title: const Text('启动时继续上次阅读'),
        value: global.autoOpenLastBook,
        onChanged: (value) => setState(() => global.autoOpenLastBook = value),
      ),
    ]);
    final mappings = global.bookPathMappings;
    Future<void> editMapping([String? prefix]) async {
      final result = await BookDialog.show<MapEntry<String, String>>(
        context: context,
        builder: (_) => BookMappingDialog(mappings: mappings, prefix: prefix),
      );
      if (result == null || !mounted) return;
      setState(() {
        mappings.remove(prefix);
        mappings[result.key] = result.value;
        global.bookPathMappings = mappings;
      });
    }

    final local = isDesktop ? _group('本地阅读', Ornament.local, [
      ListTile(
        leading: const Icon(Icons.add_link_rounded),
        title: const Text('添加路径映射'),
        subtitle: const Text('EPUB 和漫画（CBZ／ZIP）共用映射，漫画仅在「下载阅读」时直读'),
        onTap: editMapping,
      ),
      for (final entry in mappings.entries)
        ListTile(
          leading: const Icon(Icons.folder_open_rounded),
          title: Text(entry.key),
          subtitle: Text('→ ${entry.value}'),
          trailing: IconButton(
            tooltip: '移除映射',
            icon: const Icon(Icons.clear_rounded),
            onPressed: () => setState(() {
              mappings.remove(entry.key);
              global.bookPathMappings = mappings;
            }),
          ),
          onTap: () => editMapping(entry.key),
        ),
      ListTile(
        leading: const Icon(Icons.menu_book_rounded),
        title: const Text('打开本地图书'),
        subtitle: const Text('直接阅读 EPUB、CBZ 或图片 ZIP，不加入书库'),
        onTap: () => BookAgent.instance.openLocalBook(context),
      ),
      ListTile(
        leading: const Icon(Icons.history_rounded),
        title: const Text('最近打开'),
        subtitle: const Text('查看和管理本机打开过的文件'),
        onTap: () async {
          await context.push(Routes.recentFiles);
          if (mounted) setState(() {});
        },
      ),
      SwitchListTile(
        secondary: const Icon(Icons.bookmark_border_rounded),
        title: const Text('记住本地文件阅读进度'),
        subtitle: const Text('仅保存在本机，账号间共用。关闭后不续读、不新增记录，已有记录保留'),
        value: global.rememberLocalProgress,
        onChanged: (value) => setState(() => global.rememberLocalProgress = value),
      ),
      if (Platform.isWindows || Platform.isLinux)
        ListTile(
          leading: const Icon(Icons.open_in_new_rounded),
          title: const Text('注册图书打开方式'),
          subtitle: const Text('注册后可在 EPUB、CBZ 和 ZIP 文件的「打开方式」中选择本阅读器'),
          onTap: _registerBookTypes,
        ),
    ]) : null;
    final backup = _group('数据备份', Ornament.backup, [
      _actions(
        TextButton.icon(onPressed: _exportBackup, icon: const Icon(Icons.file_upload_outlined), label: const Text('导出备份')),
        TextButton.icon(onPressed: _importBackup, icon: const Icon(Icons.file_download_outlined), label: const Text('导入备份')),
      ),
    ]);
    final storage = FutureBuilder<StorageUsage?>(
      future: _usage,
      builder: (_, snapshot) => _storageGroup(snapshot.data, snapshot.hasError),
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 1120 : 640),
            child: BackdropGroup(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                children: [
                  const BookSectionHeading('设置', ornament: Ornament.settings),

                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: Column(children: [preferences, storage])),
                        const SizedBox(width: 28),
                        Expanded(flex: 5, child: Column(children: [account, ?local, backup])),
                      ],
                    )
                  else ...[
                    account,
                    preferences,
                    ?local,
                    backup,
                    storage,
                  ],
                  const SizedBox(height: 24),
                  FutureBuilder<String>(
                    future: _buildInfo,
                    builder: (_, snapshot) {
                      if (!snapshot.hasData) return const SizedBox.shrink();
                      final lines = snapshot.data!.split('\n');
                      return Center(
                        child: GlassSurface(
                          radius: 14,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          child: Text.rich(
                            TextSpan(
                              text: lines.first,
                              children: [
                                if (lines.length > 1)
                                  TextSpan(
                                    text: '\n${lines.last}',
                                    style: TextStyle(color: colorScheme.onSurfaceVariant, fontWeight: FontWeight.normal),
                                  ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colorScheme.onSurface, fontSize: 13, fontWeight: FontWeight.w500, height: 1.6),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _storageGroup(StorageUsage? usage, bool failed) {
    final colors = colorScheme;
    final items = [
      (label: '下载图书', bytes: usage?.books, color: colors.primary, open: () => context.push<void>(Routes.localBook)),
      (label: '离线索引与封面', bytes: usage?.metadata, color: colors.tertiary, open: null),
      (label: '网络图片缓存', bytes: usage?.cache, color: const Color(0xff609dcc), open: null),
      (
        label: '导入字体',
        bytes: usage?.fonts,
        color: const Color(0xff9480bb),
        open: () => ReaderPanel.show<void>(
          context,
          alignment: Alignment.centerRight,
          builder: (_) => const ReaderFontPanel(),
        ).whenComplete(_refreshStorage),
      ),
      (
        label: '自定义背景',
        bytes: usage?.paper,
        color: const Color(0xffdf8286),
        open: () => EpubReaderUiSettingsDrawer.show(context, end: null, appearance: true).whenComplete(_refreshStorage),
      ),
    ];
    final total = items.fold(0, (sum, item) => sum + (item.bytes ?? 0));
    return _group(
      '存储管理',
      Ornament.storage,
      [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  height: 9,
                  color: colors.surfaceContainerHighest,
                  child: Row(
                    children: [
                      for (final item in items)
                        if ((item.bytes ?? 0) > 0)
                          Expanded(
                            flex: item.bytes!,
                            child: ColoredBox(color: item.color, child: const SizedBox.expand()),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final item in items)
                InkWell(
                  onTap: item.open,
                  child: SizedBox(
                    height: 42,
                    child: Row(
                      children: [
                        Icon(Icons.circle, size: 9, color: item.color),
                        const SizedBox(width: 12),
                        Expanded(child: Text(item.label)),
                        Text(
                          item.bytes == null ? '—' : formatBytes(item.bytes!),
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                        SizedBox(
                          width: 20,
                          child: item.open == null
                              ? null
                              : Icon(Icons.chevron_right_rounded, size: 19, color: colors.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              Text('同版本账号共用下载目录，映射原文件不计入。', style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
            ],
          ),
        ),
        _actions(
          TextButton.icon(
            onPressed: _handleClearCache,
            icon: const Icon(Icons.cleaning_services_outlined),
            label: const Text('清除缓存'),
          ),
          TextButton.icon(
            onPressed: _handleClearAllData,
            style: TextButton.styleFrom(foregroundColor: colors.error),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('清除所有数据'),
          ),
        ),
      ],
      trailing: Text(
        failed
            ? '统计失败'
            : usage == null
            ? '统计中…'
            : formatBytes(total),
        style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _themeCard(BookTheme style, bool selected) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? colorScheme.primary : colorScheme.outlineVariant, width: selected ? 2 : 1),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(style.themeCover(Theme.brightnessOf(context) == Brightness.dark)),
              fit: BoxFit.cover,
              alignment: const Alignment(0, .7),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () {
                GlobalConstant.instance.bookTheme = style;
                _applyTheme();
              },
              child: Container(
                height: 112,
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.all(9),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xBA101018)],
                    stops: [.69, 1],
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(style.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    if (selected) const Icon(Icons.check_circle_rounded, size: 18, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _choice(IconData icon, String label, Widget options) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        overflowAlignment: OverflowBarAlignment.start,
        spacing: 8,
        overflowSpacing: 8,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon), const SizedBox(width: 16), Text(label)]),
          options,
        ],
      ),
    );
  }

  Widget _actions(Widget left, Widget right) {
    return SizedBox(
      height: 56,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const VerticalDivider(width: 1, indent: 16, endIndent: 16),
          Expanded(child: right),
        ],
      ),
    );
  }

  Widget _group(String title, Ornament ornament, List<Widget> items, {Widget? trailing}) {
    if (items.isEmpty) return const SizedBox.shrink();
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    final header = Padding(
      padding: lantern ? const EdgeInsets.fromLTRB(16, 9, 12, 8) : const EdgeInsets.fromLTRB(4, 20, 0, 8),
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        overflowAlignment: OverflowBarAlignment.start,
        spacing: 8,
        children: [
          Text(
            title,
            style: TextStyle(
              color: lantern ? colorScheme.onSurface : colorScheme.primary,
              fontSize: lantern ? 16 : 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (trailing != null) trailing else if (lantern) LanternTrim(ornament),
        ],
      ),
    );
    final card = GlassSurface(
      child: CustomPaint(
        painter: lantern ? null : settingsAccent(context, ornament),
        child: Column(
          children: [
            if (lantern) ...[header, const Divider(height: 1, indent: 16, endIndent: 16)],
            for (final (index, item) in items.indexed) ...[
              if (index > 0) const Divider(indent: 54, endIndent: 16),
              item,
            ],
            if (lantern) LanternTrim(ornament, footer: true),
          ],
        ),
      ),
    );
    if (lantern) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: SegmentedButtonTheme(
          data: SegmentedButtonThemeData(
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: Color(colorScheme.brightness == Brightness.dark ? 0xffffcf88 : 0xffffe2a9),
              selectedForegroundColor: const Color(0xff372b18),
              side: BorderSide(color: BookTheme.lantern.ink(colorScheme.brightness == Brightness.dark).withAlpha(160)),
            ),
          ),
          child: card,
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [header, card]);
  }
}
