import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/model/reading_days.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/user/pages/record_calendar_page.dart';
import 'package:komga_reader/user/views/record_cover.dart';

String _reportTitle(BookTheme theme) => switch (theme) {
  BookTheme.jade => '一卷山河',
  BookTheme.orrery => '星海书旅',
  BookTheme.petal => '花间拾页',
  BookTheme.tide => '潮声与书',
  BookTheme.folio => '岁月装帧',
  BookTheme.seasons => '四季书语',
  BookTheme.lantern => '灯下流年',
  BookTheme.plain => '阅读这一年',
};

class AnnualReportEntry extends StatelessWidget {
  const AnnualReportEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GlassSurface(
      ornament: Ornament.ranking,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: Icon(Icons.auto_stories_outlined, size: 30, color: colors.primary),
        title: const Text('年度阅读报告', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(_reportTitle(BookTheme.of(context))),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.push(Routes.annualReport),
      ),
    );
  }
}

class AnnualReportPage extends StatefulWidget {
  const AnnualReportPage({super.key});

  @override
  State<AnnualReportPage> createState() => _AnnualReportPageState();
}

typedef _Report = ({
  List<int> years,
  int year,
  ReadingAnalysis stats,
  Map<String, BookInfo> books,
  List<ReadBookmark> highlights,
  int bookmarks,
});

class _AnnualReportPageState extends State<AnnualReportPage> {
  final db = DriftDB.instance;
  int? _selected;
  late Stream<_Report?> _report = _load();

  Stream<_Report?> _load() => db.readRecordDao.watchYears().asyncMap((years) async {
    if (years.isEmpty) return null;
    final year = years.contains(_selected) ? _selected! : years.first;
    final now = DateTime.now();
    final start = DateTime(year);
    final end = year == now.year ? DateTime(year, now.month, now.day + 1) : DateTime(year + 1);
    final owner = db.owner;
    final records = await db.readRecordDao.intervals(start, end, owner).get();
    final stats = ReadingAnalysis(records, start, end);
    final marks = await db.readBookmarkDao.inYear(start, end, owner);
    final highlights = marks.where((m) => m.kind == 'highlight').toList();
    final ids = {...stats.books.keys, for (final m in highlights) m.bookId};
    final books = await db.bookInfoDao.getByBookIds(ids);
    return (
      years: years,
      year: year,
      stats: stats,
      books: books,
      highlights: highlights,
      bookmarks: marks.length - highlights.length,
    );
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: StreamBuilder(
      stream: _report,
      builder: (context, snapshot) {
        final data = snapshot.data;
        return Column(
          children: [
            TitleBar(
              title: '年度阅读报告',
              actions: data == null
                  ? null
                  : [
                      GlassMenuButton<int>(
                        context,
                        tooltip: '选择年份',
                        position: PopupMenuPosition.under,
                        items: [
                          for (final year in data.years)
                            CheckedPopupMenuItem(value: year, checked: year == data.year, child: Text('$year 年')),
                        ],
                        onSelected: (year) {
                          if (year == data.year) return;
                          setState(() {
                            _selected = year;
                            _report = _load();
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(children: [Text('${data.year}'), const Icon(Icons.arrow_drop_down_rounded)]),
                        ),
                      ),
                    ],
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: snapshot.hasError
                    ? const Center(child: Text('无法读取年度报告'))
                    : snapshot.connectionState == ConnectionState.waiting && data == null
                    ? const Center(child: LoadingBooks())
                    : data == null || data.stats.days.isEmpty
                    ? const CommonEmptyView(hintText: '有了阅读记录，就能在这里回顾这一年')
                    : _YearView(key: ValueKey(data.year), data: data),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _YearView extends StatefulWidget {
  final _Report data;
  const _YearView({super.key, required this.data});

  @override
  State<_YearView> createState() => _YearViewState();
}

class _YearViewState extends State<_YearView> {
  _Report get data => widget.data;
  ReadingAnalysis get stats => data.stats;
  ColorScheme get colors => Theme.of(context).colorScheme;
  int _quote = 0;
  int? _month;
  bool _all = false;

  String _name(String id) => data.books[id]?.displayTitle ?? '未知图书（$id）';
  String _duration(int micros) => readingDuration((micros / Duration.microsecondsPerSecond).round());

  Widget _section(String title, Ornament ornament, List<Widget> children) => GlassSurface(
    ornament: ornament,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        BookSectionHeading(title, ornament: ornament),
        ...children,
      ],
    ),
  );

  Widget _cover(String id, String tag) => ClipRRect(
    borderRadius: BorderRadius.circular(7),
    child: RecordCover(id, heroTag: tag),
  );

  Widget _intro() {
    final theme = BookTheme.of(context);
    final year = data.year;
    final now = DateTime.now();
    final id = stats.rankedBooks.first.key;
    final tag = 'year-intro-$year-$id';
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BannerArt(
            style: theme,
            ornament: Ornament.footprints,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              decoration: theme == BookTheme.plain
                  ? null
                  : BoxDecoration(
                      gradient: LinearGradient(
                        colors: [colors.surface.withAlpha(235), colors.surface.withAlpha(185), colors.surface.withAlpha(15)],
                        stops: const [0, .46, 1],
                      ),
                    ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          year == now.year ? '$year 年 · 截至 ${now.month} 月 ${now.day} 日' : '$year 年',
                          style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _reportTitle(theme),
                          style: TextStyle(
                            fontSize: 29,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          readingDuration(stats.total.seconds),
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: colors.primary),
                        ),
                        const Text('累计阅读时长', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Transform.rotate(
                    angle: theme == BookTheme.plain ? 0 : .065,
                    child: InkWell(
                      onTap: () => RecordCover.openBook(context, id, tag),
                      child: SizedBox(width: 78, height: 111, child: _cover(id, tag)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: colors.surfaceContainerLow,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 14,
              runSpacing: 10,
              children: [
                for (final (value, label) in [
                  ('${stats.days.length} 天', '阅读天数'),
                  ('${stats.books.length} 本', '读过的书'),
                  ('${stats.longestStreak} 天', '最长连续阅读'),
                ])
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19)),
                      Text(label, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _volume() {
    final pages = stats.pageMicros;
    final total = stats.total;
    final words = total.micros - pages;
    return _section('读过的世界', Ornament.library, [
      for (final (label, micros, count) in [
        ('EPUB', words, (ReadingTotals()..words = total.words).volume(empty: '')),
        ('漫画与 PDF', pages, (ReadingTotals()..pages = total.pages).volume(empty: '')),
      ])
        if (micros > 0) ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text([label, if (count.isNotEmpty) count].join(' · '), style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${_duration(micros)} · ${(100 * micros / total.micros).round()}%'),
            ],
          ),
          LinearProgressIndicator(value: micros / total.micros, borderRadius: BorderRadius.circular(5), minHeight: 7),
        ],
    ]);
  }

  Widget _ranking() => _section('陪伴最久的书', Ornament.ranking, [
    for (final (index, entry) in stats.topBooks.indexed)
      Builder(
        builder: (context) {
          final id = entry.key;
          final tag = 'year-rank-${data.year}-$id';
          final first = index == 0;
          final width = first ? 68.0 : 40.0;
          return InkWell(
            onTap: () => RecordCover.openBook(context, id, tag),
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  child: Text(
                    '0${index + 1}',
                    style: TextStyle(fontWeight: FontWeight.bold, color: colors.primary),
                  ),
                ),
                SizedBox(width: width, height: width * 1.414, child: _cover(id, tag)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 5,
                    children: [
                      Text(
                        _name(id),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: first ? 17 : 15, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        [
                          readingDuration(entry.value.seconds),
                          if (first && stats.total.micros > 0)
                            '占全年 ${(100 * entry.value.micros / stats.total.micros).round()}%',
                        ].join(' · '),
                        style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          );
        },
      ),
  ]);

  Widget _hours() {
    final hours = stats.hours;
    final peak = hours.reduce(math.max);
    final pairs = List.generate(24, (i) => hours[i] + hours[(i + 1) % 24]);
    final start = pairs.indexOf(pairs.reduce(math.max));
    String clock(int hour) => '${(hour % 24).toString().padLeft(2, '0')}:00';
    final slots = stats.slots;
    final maxSlot = slots.reduce(math.max);
    final name = maxSlot * 3 <= slots.fold(0, (a, b) => a + b)
        ? '全天候阅读者'
        : ['深夜读书人', '晨光阅读者', '午后漫游者', '灯下读书人'][slots.indexOf(maxSlot)];
    return _section('阅读时光', Ornament.time, [
      Text(
        name,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colors.primary),
      ),
      Text('读得最多的两小时  ${clock(start)} – ${clock(start + 2)}'),
      SizedBox(
        height: 68,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 3,
          children: [
            for (final (hour, value) in hours.indexed)
              Expanded(
                child: Tooltip(
                  message: '${clock(hour)} · ${_duration(value)}',
                  child: Container(
                    height: 3 + 65 * value / peak,
                    decoration: BoxDecoration(
                      color: hour == start || hour == (start + 1) % 24 ? colors.primary : colors.primary.withValues(alpha: .32),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('凌晨'), Text('上午'), Text('下午'), Text('夜晚')]),
      Text('仅统计有起止时间的阅读记录', style: Theme.of(context).textTheme.bodySmall),
    ]);
  }

  Widget _excerpts() {
    final quotes = data.highlights;
    final mark = quotes.isEmpty ? null : quotes[_quote % quotes.length];
    return _section('留下的句子', Ornament.bookmark, [
      Text('${quotes.length} 条划线  ·  ${data.bookmarks} 个书签'),
      if (mark != null) ...[
        Text(mark.content, maxLines: 8, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, height: 1.75)),
        Text(
          '—— ${_name(mark.bookId)}',
          textAlign: TextAlign.end,
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          children: [
            if (quotes.length > 1)
              TextButton.icon(
                onPressed: () =>
                    setState(() => _quote = (_quote + 1 + math.Random().nextInt(quotes.length - 1)) % quotes.length),
                icon: const Icon(Icons.shuffle_rounded, size: 18),
                label: const Text('换一句'),
              ),
            FilledButton.tonal(
              onPressed: () => BookAgent.instance.openReader(
                context,
                bookId: mark.bookId,
                incognito: true,
                bookmark: mark,
              ),
              child: const Text('查看原文'),
            ),
          ],
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final ranked = stats.rankedBooks;
    final count = _all ? ranked.length : math.min(12, ranked.length);
    return BackdropGroup(
      child: CustomScrollView(
        key: PageStorageKey(data.year),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(
              children: [
                _intro(),
                const SizedBox(height: 14),
                _Heatmap(
                  year: data.year,
                  days: stats.days,
                  month: _month,
                  onMonth: (month) => setState(() => _month = month),
                ),
                const SizedBox(height: 14),
                if (stats.total.micros > 0) _volume(),
                const SizedBox(height: 14),
                _ranking(),
                if (stats.hours.any((value) => value > 0)) ...[const SizedBox(height: 14), _hours()],
                if (data.bookmarks > 0 || data.highlights.isNotEmpty) ...[const SizedBox(height: 14), _excerpts()],
                const SizedBox(height: 22),
                BookSectionHeading('年度书墙 · ${ranked.length} 本', ornament: Ornament.library),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 128,
                mainAxisExtent: 174,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: count,
              itemBuilder: (context, i) {
                final id = ranked[i].key;
                final tag = 'year-wall-${data.year}-$id';
                return InkWell(
                  onTap: () => RecordCover.openBook(context, id, tag),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      Expanded(child: _cover(id, tag)),
                      Text(_name(id), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  if (ranked.length > 12)
                    TextButton(
                      onPressed: () => setState(() => _all = !_all),
                      child: Text(_all ? '收起书墙' : '查看全部 ${ranked.length} 本'),
                    ),
                  const SizedBox(height: 12),
                  Text('愿下一页，仍有好故事。', style: TextStyle(color: colors.onSurfaceVariant, letterSpacing: 2)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  final int year;
  final Map<DateTime, ReadingTotals> days;
  final int? month;
  final ValueChanged<int> onMonth;
  const _Heatmap({required this.year, required this.days, required this.month, required this.onMonth});

  Future<void> _openDay(BuildContext context, DateTime date) async {
    final days = await DriftDB.instance.readRecordDao.watchMonth(date).first;
    if (context.mounted && days[date] != null) await showReadingDay(context, date, days[date]!);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final peak = days.keys.reduce((a, b) => days[a]!.micros >= days[b]!.micros ? a : b);
    final months = List.filled(12, 0);
    for (final day in days.entries) {
      months[day.key.month - 1] += day.value.micros;
    }
    final busiest = months.indexOf(months.reduce(math.max)) + 1;
    final selected = month ?? busiest;
    final active = days.keys.where((date) => date.month == selected).toList()..sort();
    final total = readingDuration((months[selected - 1] / Duration.microsecondsPerSecond).round());
    return GlassSurface(
      padding: const EdgeInsets.all(16),
      ornament: Ornament.calendar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const BookSectionHeading('阅读足迹', ornament: Ornament.calendar),
          Text(
            '读得最多的月份  $busiest 月 · ${readingDuration((months[busiest - 1] / Duration.microsecondsPerSecond).round())}\n'
            '读得最久的一天  ${peak.month} 月 ${peak.day} 日 · ${readingDuration(days[peak]!.seconds)}',
            style: const TextStyle(height: 1.65),
          ),
          LayoutBuilder(
            builder: (context, bounds) {
              final columns = bounds.maxWidth >= 620
                  ? 6
                  : bounds.maxWidth >= 420
                  ? 4
                  : 3;
              final width = (bounds.maxWidth - (columns - 1) * 8) / columns;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var m = 1; m <= 12; m++)
                    SizedBox(
                      width: width,
                      child: Material(
                        color: m == selected ? colors.primaryContainer : colors.surface.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          onTap: months[m - 1] == 0 ? null : () => onMonth(m),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.all(7),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                Text(
                                  '$m 月',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: m == selected ? colors.onPrimaryContainer : colors.onSurfaceVariant,
                                  ),
                                ),
                                AspectRatio(
                                  aspectRatio: 7 / 5.4,
                                  child: CustomPaint(painter: _MonthGrid(year, m, days, days[peak]!.micros, colors)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          Text(
            '$selected 月  ·  ${active.length} 天  ·  $total',
            style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final date in active)
                ActionChip(
                  label: Text('${date.day} 日'),
                  tooltip: readingDuration(days[date]!.seconds),
                  onPressed: () => _openDay(context, date),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthGrid extends CustomPainter {
  final int year, month, maxMicros;
  final Map<DateTime, ReadingTotals> days;
  final ColorScheme colors;
  const _MonthGrid(this.year, this.month, this.days, this.maxMicros, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final first = DateTime(year, month).weekday - 1;
    final w = size.width / 7, h = size.height / 6;
    final paint = Paint();
    final count = DateUtils.getDaysInMonth(year, month);
    for (var day = 1; day <= count; day++) {
      final index = first + day - 1;
      final time = days[DateTime(year, month, day)]?.micros ?? 0;
      paint.color = time == 0
          ? colors.onSurface.withValues(alpha: .08)
          : colors.primary.withValues(alpha: .25 + .75 * math.sqrt(time / maxMicros));
      final rect = Rect.fromLTWH(index % 7 * w, index ~/ 7 * h, w, h).deflate(1);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), paint);
    }
  }

  @override
  bool shouldRepaint(_MonthGrid old) => old.days != days || old.colors != colors || old.year != year || old.month != month;
}
