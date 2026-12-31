import 'dart:async';
import 'dart:math';

import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/extension/date_time_extension.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/model/reading_days.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:material_ui/material_ui.dart';

class ReadingAnalysisPage extends StatefulWidget {
  const ReadingAnalysisPage({super.key});

  @override
  State<ReadingAnalysisPage> createState() => _ReadingAnalysisPageState();
}

class _ReadingAnalysisPageState extends State<ReadingAnalysisPage> {
  static const _ranges = ['近30天', '近90天', '近12个月', '全部'];
  String get _unit => const ['日', '周', '月', '年'][_range];
  int _range = 0;
  DateTime? _selectedEnd;
  late final StreamSubscription<UpdateReadRecordEvent> _updates;
  late DateTime _today;
  DateTime? _start;
  Timer? _midnight;
  late Stream<(ReadingAnalysis, Map<String, BookInfo>)> _data;

  @override
  void initState() {
    super.initState();
    _load();
    _updates = EventUtil.listen<UpdateReadRecordEvent>(onData: (_) => setState(_load));
  }

  void _load() {
    final now = DateTime.now();
    final today = _today = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);
    _midnight?.cancel();
    _midnight = Timer(end.difference(now), () => setState(_load));
    final start = _start = switch (_range) {
      0 => DateTime(today.year, today.month, today.day - 29),
      1 => DateTime(today.year, today.month, today.day - 89),
      2 => DateTime(today.year, today.month - 11),
      _ => null,
    };
    final db = DriftDB.instance;
    _data = db.readRecordDao.intervals(start, end, db.owner).watch().asyncMap((records) async {
      final stats = ReadingAnalysis(records, start, end);
      final books = await db.bookInfoDao.getByBookIds(stats.topBooks.map((e) => e.key));
      return (stats, books);
    });
  }

  @override
  void dispose() {
    _updates.cancel();
    _midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const TitleBar(title: '阅读分析'),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      for (final (i, label) in _ranges.indexed)
                        ChoiceChip(
                          label: Text(label),
                          selected: _range == i,
                          onSelected: (selected) {
                            if (!selected) return;
                            setState(() {
                              _range = i;
                              _selectedEnd = null;
                              _load();
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder(
                    key: ValueKey((_range, _today)),
                    stream: _data,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return const Center(child: Text('读取统计失败'));
                      if (!snapshot.hasData) return const Center(child: LoadingBooks());
                      final (stats, books) = snapshot.requireData;
                      if (stats.days.isEmpty) return const CommonEmptyView(hintText: '这段时间还没有阅读记录');
                      return BackdropGroup(child: _report(stats, books));
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _report(ReadingAnalysis stats, Map<String, BookInfo> books) {
    final start = _start ?? stats.days.keys.reduce((a, b) => a.isBefore(b) ? a : b);
    final peak = stats.days.entries.reduce((a, b) => a.value.seconds >= b.value.seconds ? a : b);
    final colors = Theme.of(context).colorScheme;
    final volume = stats.total.volume(showFormat: true, empty: '');
    final trend = _card(Ornament.analysis, '阅读趋势 · 按$_unit', _trend(start, stats.days));
    final slots = _card(Ornament.time, '阅读时段', [
      ..._bars(['00–06时', '06–12时', '12–18时', '18–24时'], stats.slots),
      Text(
        '仅统计有起止时间的会话，历史日汇总计入总量和趋势',
        style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
      ),
    ]);
    final ranking = _card(Ornament.ranking, '阅读时长排行', [
      for (final (i, entry) in stats.topBooks.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Text(
                '${i + 1}',
                style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(books[entry.key]?.displayTitle ?? '未知图书'),
                    Text(entry.value.volume(), style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Text(readingDuration(entry.value.seconds)),
            ],
          ),
        ),
    ]);
    return Column(
      children: [
        GlassSurface(
          ornament: Ornament.history,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  '${start.toDateString()} 至 ${_today.toDateString()}',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  readingDuration(stats.total.seconds),
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: colors.primary),
                ),
                const Text('累计阅读时长'),
                if (volume.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    volume,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
                  ),
                ],
                const Divider(height: 30),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    for (final (label, value) in [
                      ('读过', '${stats.books.length} 本'),
                      ('阅读天数', '${stats.days.length} 天'),
                      ('最长连续阅读', '${stats.longestStreak} 天'),
                      ('阅读日均时长', readingDuration((stats.total.seconds / stats.days.length).round())),
                    ])
                      Column(
                        children: [
                          Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                          Text(label, style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant)),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '读得最多的一天  ${peak.key.toDateString()} · ${readingDuration(peak.value.seconds)}',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _card(Ornament.time, '阅读速度', [
          Row(children: [
            _speed('EPUB', stats.wordSpeed.perMinute?.toStringAsFixed(0), '字/分钟'),
            _speed('漫画', stats.pageSpeed.perMinute?.toStringAsFixed(1), '页/分钟'),
          ]),
          const SizedBox(height: 12),
          Text(
            '仅统计阅读量和时长均大于 0 的会话，不含历史日汇总', style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
        ]),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final details = Column(children: [slots, const SizedBox(height: 14), ranking]);
            if (constraints.maxWidth < 740) return Column(children: [trend, const SizedBox(height: 14), details]);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: trend),
                const SizedBox(width: 16),
                Expanded(child: details),
              ],
            );
          },
        ),
      ],
    );
  }

  List<Widget> _trend(DateTime start, Map<DateTime, ReadingTotals> days) {
    final colors = Theme.of(context).colorScheme;
    final periods = <({DateTime end, String tick, String label, int seconds, String volume})>[];
    String shortDate(DateTime day) => '${day.month}/${day.day}';
    var date = start;
    while (!date.isAfter(_today)) {
      final first = date;
      final next = switch (_range) {
        0 => DateTime(date.year, date.month, date.day + 1),
        1 => DateTime(date.year, date.month, date.day + 8 - date.weekday),
        2 => DateTime(date.year, date.month + 1),
        _ => DateTime(date.year + 1),
      };
      final totals = ReadingTotals();
      while (date.isBefore(next) && !date.isAfter(_today)) {
        final day = days[date];
        if (day != null) {
          totals.micros += day.micros;
          totals.words += day.words;
          totals.pages += day.pages;
        }
        date = DateTime(date.year, date.month, date.day + 1);
      }
      final last = DateTime(date.year, date.month, date.day - 1);
      final tick = switch (_range) {
        0 || 1 => shortDate(first),
        2 => '${first.month}月',
        _ => '${first.year}年',
      };
      final label = switch (_range) {
        0 => first.toDateString(),
        1 => first == last ? tick : '$tick – ${shortDate(last)}',
        2 => '${first.year}年$tick',
        _ => tick,
      };
      periods.add((
        end: last,
        tick: tick,
        label: label,
        seconds: totals.seconds,
        volume: totals.seconds == 0 ? '未阅读' : totals.volume(showFormat: true),
      ));
    }

    final peak = periods.map((p) => p.seconds).reduce(max);
    final match = periods.indexWhere((p) => p.end == _selectedEnd);
    final selected = match < 0 ? periods.length - 1 : match;
    void select(int index) => setState(() => _selectedEnd = periods[index].end);
    String detail(int index) => '${periods[index].label} · ${readingDuration(periods[index].seconds)}';
    final axis = TextStyle(fontSize: 12, color: colors.onSurfaceVariant);
    Widget atBar(int index, Widget child) => FractionalTranslation(
      translation: Offset((index + .5) / periods.length - .5, 0),
      child: Center(child: child),
    );
    return [
      Row(
        children: [
          if (periods.length > 1)
            IconButton(
              tooltip: '上一$_unit',
              onPressed: selected == 0 ? null : () => select(selected - 1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                detail(selected),
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (periods.length > 1)
            IconButton(
              tooltip: '下一$_unit',
              onPressed: selected == periods.length - 1 ? null : () => select(selected + 1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
        ],
      ),
      Semantics(
        liveRegion: true,
        child: Text(
          periods[selected].volume,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, period) in periods.indexed)
              Expanded(
                child: Semantics(
                  label: '${detail(i)}，${period.volume}',
                  selected: selected == i,
                  button: true,
                  child: InkWell(
                    onTap: () => select(i),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 26,
                          height: period.seconds == 0 ? 3 : max(5, 150 * period.seconds / peak),
                          decoration: BoxDecoration(
                            color: selected == i
                                ? colors.primary
                                : colors.primary.withValues(alpha: period.seconds == 0 ? .16 : .45),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      atBar(
        selected,
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          width: 5,
          height: 5,
          decoration: BoxDecoration(shape: BoxShape.circle, color: colors.primary),
        ),
      ),
      Stack(
        children: [
          if (periods.length <= 5)
            for (final (i, period) in periods.indexed) atBar(i, Text(period.tick, style: axis))
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(periods.first.tick, style: axis),
            ),
            atBar(periods.length ~/ 2, Text(periods[periods.length ~/ 2].tick, style: axis)),
            Align(
              alignment: Alignment.centerRight,
              child: Text(periods.last.tick, style: axis),
            ),
          ],
        ],
      ),
    ];
  }

  List<Widget> _bars(List<String> labels, List<int> values) {
    final peak = values.reduce(max);
    return [
      for (final (i, seconds) in values.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: Text(labels[i])),
                  Text(readingDuration(seconds)),
                ],
              ),
              const SizedBox(height: 5),
              LinearProgressIndicator(value: seconds / peak, minHeight: 7, borderRadius: BorderRadius.circular(4)),
            ],
          ),
        ),
    ];
  }

  Widget _speed(String label, String? speed, String unit) => Expanded(
    child: Column(children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text(
        speed == null ? '有效阅读不足 10 分钟' : '$speed $unit',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: speed == null ? 13 : 17,
          fontWeight: speed == null ? FontWeight.normal : FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    ]),
  );

  Widget _card(Ornament ornament, String title, List<Widget> children) => GlassSurface(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [BookSectionHeading(title, ornament: ornament), const SizedBox(height: 6), ...children]),
    ),
  );
}
