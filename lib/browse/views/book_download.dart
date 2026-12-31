import 'package:dio/dio.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/browse/cubits/series_cubit.dart';
import 'package:komga_reader/common/file_utils.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:material_ui/material_ui.dart';

String _label(Book book) =>
    book.hasSeries && book.metadata.number.isNotEmpty ? '${book.metadata.number} · ${book.displayTitle}' : book.displayTitle;

class SeriesDownloadPanel extends StatefulWidget {
  final SeriesCubit series;
  final Alignment alignment;
  const SeriesDownloadPanel._(this.series, this.alignment);

  static Future<void> show(BuildContext context, SeriesCubit series) async {
    final alignment = ReaderPanel.quickAlignment;
    final books = await ReaderPanel.show<List<Book>>(
      context,
      alignment: alignment,
      builder: (_) => SeriesDownloadPanel._(series, alignment),
    );
    if (books != null && context.mounted) await DownloadDialog.show(context, books);
  }

  @override
  State<SeriesDownloadPanel> createState() => _SeriesDownloadPanelState();
}

class _SeriesDownloadPanelState extends State<SeriesDownloadPanel> {
  final _loading = CancelToken();
  List<Book>? _books;
  final _available = <String, Book>{};
  final _states = <String, DownloadState>{};
  final _selected = <String>{};
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _loading.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    _available.clear();
    _states.clear();
    try {
      final books = await widget.series.booksForDownload(_loading);
      if (!mounted) return;
      for (final book in books) {
        if (!book.canDownload) continue;
        final state = await BookAgent.instance.downloadState(book);
        if (!mounted) return;
        _states[book.id] = state;
        if (state != DownloadState.current) _available[book.id] = book;
      }
      _books = books;
      _selected.addAll(_available.keys);
    } catch (_) {
      if (!mounted) return;
      _failed = true;
    }
    setState(() {});
  }

  void _select(Iterable<String> ids) => setState(() {
    _selected
      ..clear()
      ..addAll(ids);
  });

  @override
  Widget build(BuildContext context) {
    final books = _books;
    return ReaderPanel(
      title: '批量下载',
      icon: Icons.download_rounded,
      alignment: widget.alignment,
      child: _failed
          ? SizedBox(
              height: 180,
              child: CommonErrorView(
                message: '加载系列图书失败',
                onTap: () {
                  setState(() => _failed = false);
                  _load();
                },
              ),
            )
          : books == null
          ? const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())
          : _list(context, books),
    );
  }

  Widget _list(BuildContext context, List<Book> books) {
    final selected = _available.values.where((book) => _selected.contains(book.id));
    final bytes = selected.fold<int>(0, (sum, book) => sum + book.sizeBytes);
    final updates = _states.keys.where((id) => _states[id] == DownloadState.update);
    final downloaded = _states.length - _available.length;
    final all = _selected.length == _available.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              Text('共 ${books.length} 本 · 已下载 $downloaded 本${updates.isEmpty ? '' : ' · 有更新 ${updates.length} 本'}'),
              if (_available.isNotEmpty)
                Wrap(
                  spacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(onPressed: () => _select(all ? [] : _available.keys), child: Text(all ? '清空' : '全选')),
                    TextButton(
                      onPressed: () => _select(_available.values.where((book) => book.readProgress == null).map((book) => book.id)),
                      child: const Text('只选未读'),
                    ),
                    if (updates.isNotEmpty) TextButton(onPressed: () => _select(updates), child: const Text('只选更新')),
                  ],
                )
              else
                const SizedBox(height: 12),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: ListView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: books.length,
            itemBuilder: (_, i) {
              final book = books[i];
              final available = _available.containsKey(book.id);
              final status = switch (book.media.mediaType) {
                _ when book.deleted => '已移除',
                BookMediaType.pdf => 'PDF · 仅在线阅读',
                BookMediaType.unknown => '不支持下载',
                _ => switch (_states[book.id]!) {
                  DownloadState.current => '已下载',
                  DownloadState.update => '有更新',
                  DownloadState.repair => '需要重下',
                  DownloadState.missing => '未下载',
                },
              };
              final read = book.readProgress == null
                  ? '未读'
                  : book.readProgress!.completed
                  ? '已读'
                  : '在读';
              return CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                value: _selected.contains(book.id),
                onChanged: available
                    ? (value) => setState(() {
                        if (value!) {
                          _selected.add(book.id);
                        } else {
                          _selected.remove(book.id);
                        }
                      })
                    : null,
                title: Text(_label(book), maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  available ? '$status · $read · ${book.media.mediaType.name()} · ${formatBytes(book.sizeBytes)}' : status,
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _selected.isEmpty ? null : () => ReaderPanel.dismiss(context, selected.toList()),
              icon: const Icon(Icons.download_rounded),
              label: Text(_available.isEmpty ? '没有待下载的图书' : '下载 ${_selected.length} 本 · ${formatBytes(bytes)}'),
            ),
          ),
        ),
      ],
    );
  }
}

class DownloadDialog extends StatefulWidget {
  final List<Book> books;
  const DownloadDialog._(this.books);

  static Future<void> show(BuildContext context, List<Book> books) =>
      BookDialog.show<void>(context: context, builder: (_) => DownloadDialog._(books));

  @override
  State<DownloadDialog> createState() => _DownloadDialogState();
}

class _DownloadDialogState extends State<DownloadDialog> {
  final _failed = <Book, String>{};
  CancelToken? _cancel;
  int _saved = 0;
  String _title = '';
  String _stage = '';
  int? _percent;

  @override
  void initState() {
    super.initState();
    _run(widget.books);
  }

  @override
  void dispose() {
    _cancel?.cancel();
    super.dispose();
  }

  void _stop() => setState(() => _cancel!.cancel());

  Future<void> _run(List<Book> books) async {
    _failed.clear();
    for (final book in books) {
      // Dio 的取消监听会持有响应，令牌只跟随当前一本。
      final cancel = _cancel = CancelToken();
      setState(() {
        _title = _label(book);
        _stage = '准备下载';
        _percent = null;
      });
      try {
        await BookAgent.instance.downloadBook(book, (
          cancel: cancel,
          report: (stage, percent, detail) {
            if (!mounted || cancel.isCancelled) return;
            setState(() {
              _stage = detail.isEmpty ? stage : '$stage · $detail';
              _percent = percent;
            });
          },
        ));
        _saved++;
      } on DioException catch (error) {
        if (CancelToken.isCancel(error)) break;
        _failed[book] = error.response?.statusCode == 403 ? '无下载权限' : '请求失败';
      } catch (_) {
        _failed[book] = '无法保存或解析原包';
      }
      if (cancel.isCancelled) break;
    }
    if (!mounted) return;
    setState(() => _cancel = null);
    if (_saved == widget.books.length) {
      Navigator.pop(context);
      SmartDialog.showToast(_saved == 1 ? '已下载到本地图书' : '已下载 $_saved 本图书');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cancel = _cancel;
    final total = widget.books.length;
    final stopped = total - _saved - _failed.length;
    return PopScope(
      canPop: cancel == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _cancel != null) _stop();
      },
      child: BookDialog(
        icon: Icons.download_rounded,
        title: cancel == null ? '下载结果' : '下载图书',
        onClose: cancel == null ? null : _stop,
        actions: [
          if (cancel != null)
            TextButton(onPressed: cancel.isCancelled ? null : _stop, child: Text(cancel.isCancelled ? '正在停止…' : '取消下载'))
          else ...[
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
            if (_failed.isNotEmpty) FilledButton(onPressed: () => _run(_failed.keys.toList()), child: const Text('重试失败项')),
          ],
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            Text('共 $total 本 · 已下载 $_saved 本 · 失败 ${_failed.length} 本'),
            if (cancel != null) ...[
              Text(_title, maxLines: 2, overflow: TextOverflow.ellipsis),
              LinearProgressIndicator(value: _percent == null ? null : _percent! / 100),
              Text(_stage, style: Theme.of(context).textTheme.bodySmall),
            ] else ...[
              if (stopped > 0) Text('已取消 $stopped 本，已下载的图书会保留'),
              for (final entry in _failed.entries) Text('${_label(entry.key)} · ${entry.value}'),
            ],
          ],
        ),
      ),
    );
  }
}
