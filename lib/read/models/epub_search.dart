import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/models/read_bookmark_locator.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';

typedef EpubSearchHit = ({int chapter, String content, Map<String, dynamic> locator});

enum SearchScope { book, chapter, before }

class EpubSearch {
  final Future<EpubIndex> _index;
  final Future<Map<String, dynamic>?> Function() _screenStart;
  EpubSearch(this._index, this._screenStart);

  String query = '';
  SearchScope scope = SearchScope.book;
  EpubReaderIndex? position;
  Map<String, dynamic>? selectionStart;
  int _limit = 0;
  int _loadedUntil = 0;
  double scroll = 0;
  static final _spaces = RegExp(r'\s+');
  late Pattern _pattern;
  var _request = 0;
  bool running = false;
  String? error;
  int skipped = 0;
  late EpubIndex _book;
  final chapters = <int>[];
  final _starts = <int>[];
  final counts = <int, int>{};
  var _texts = <int, String>{};

  void closePanel() {
    _request++;
    _texts.clear();
    _loadedUntil = 0;
  }

  void reset(String value, SearchScope scope, EpubReaderIndex position, {Map<String, dynamic>? selectionStart}) {
    _request++;
    error = null;
    query = value.trim();
    this.scope = scope;
    this.position = position;
    this.selectionStart = selectionStart;
    _pattern = _searchPattern(query);
    chapters.clear();
    _starts.clear();
    counts.clear();
    running = query.isNotEmpty;
    skipped = 0;
    scroll = 0;
  }

  Future<void> start(VoidCallback changed) async {
    if (!running) return;
    final request = ++_request;
    try {
      final index = await _index;
      if (request != _request) return;
      _book = index;
      final chapter = position!.chapter;
      final from = scope == SearchScope.chapter ? chapter : 0;
      final end = scope == SearchScope.book ? index.offsets.length - 1 : chapter + 1;
      if (scope != SearchScope.chapter && _loadedUntil < end) {
        final texts = await _readBook(index.textFile, index.offsets.sublist(0, end + 1));
        if (request != _request) return;
        _texts = texts;
        _loadedUntil = end;
      }
      if (scope == SearchScope.before) {
        final boundary = selectionStart ?? await _screenStart();
        if (request != _request) return;
        _limit = boundary == null ? 0 : _searchOffset(chapter, boundary);
      }
      for (var i = from; i < end; i++) {
        final before = _starts.length;
        final text = _text(i);
        final visible = scope == SearchScope.before && i == chapter ? text.substring(0, _limit) : text;
        for (final match in _pattern.allMatches(visible)) {
          chapters.add(i);
          _starts.add(match.start);
        }
        if (_starts.length > before) counts[i] = _starts.length - before;
      }
      skipped = index.skipped.where((i) => i >= from && i < end).length;
    } catch (_) {
      if (request != _request) return;
      error = '无法读取搜索索引';
    }
    running = false;
    changed();
  }

  String _text(int chapter) => _texts.putIfAbsent(chapter, () => _book.text(chapter));

  // 索引省略注音，先还原成书签原文，再用边界两侧的文字确认唯一位置。
  String _source(int chapter) {
    final text = _text(chapter);
    final raw = StringBuffer();
    var last = 0;
    for (final (at, reading) in _book.readings(chapter)) {
      raw
        ..write(text.substring(last, at))
        ..write(reading);
      last = at;
    }
    if (raw.isEmpty) return text;
    return (raw..write(text.substring(last))).toString();
  }

  int _searchOffset(int chapter, Map<String, dynamic> boundary) {
    final start = BookmarkText(_source(chapter)).locateBoundary(boundary);
    if (start == null) return 0;
    var offset = start;
    for (final (at, reading) in _book.readings(chapter)) {
      if (at >= offset) break;
      offset = max(at, offset - reading.length);
    }
    return offset;
  }

  ({String before, String content, String after}) preview(int index) {
    final chapter = chapters[index];
    final text = _text(chapter);
    final start = _starts[index];
    final end = _pattern.matchAsPrefix(text, start)!.end;
    final limit = scope == SearchScope.before && chapter == position!.chapter ? _limit : text.length;
    String clean(String s) => s.replaceAll('\uFFFC', ' ').replaceAll(_spaces, ' ');
    return (
      before: clean(text.substring(max(0, start - 20), start)).trimLeft(),
      content: clean(text.substring(start, end)),
      after: clean(text.substring(end, min(limit, end + 34))).trimRight(),
    );
  }

  EpubSearchHit resolve(int index) {
    final chapter = chapters[index];
    final readings = _book.readings(chapter);
    final text = _text(chapter);
    final start = _starts[index];
    final end = _pattern.matchAsPrefix(text, start)!.end;
    var from = start, to = end;
    for (final (at, reading) in readings) {
      if (at <= start) from += reading.length;
      if (at <= end) to += reading.length;
    }
    final source = _source(chapter);
    final content = source.substring(from, to);
    return (chapter: chapter, content: content, locator: BookmarkText(source).locator(from, content));
  }
}

Pattern _searchPattern(String query) {
  // Dart 3.14 长篇中文实测：单字直接匹配更快，多字用正则更快。字母仍需忽略大小写。
  if (query.length == 1 && query.toLowerCase() == query.toUpperCase()) return query;
  return RegExp(query.split(EpubSearch._spaces).map(RegExp.escape).join(r'\s+'), caseSensitive: false);
}

Future<Map<int, String>> _readBook(String path, List<int> offsets) => Isolate.run(() {
  final file = File(path).openSync();
  final Uint8List bytes;
  try {
    bytes = file.readSync(offsets.last);
  } finally {
    file.closeSync();
  }
  return {for (var i = 0; i < offsets.length - 1; i++) i: utf8.decoder.convert(bytes, offsets[i], offsets[i + 1])};
});
