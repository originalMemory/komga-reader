import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/extension/date_time_extension.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/model/reading_days.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/user/cubits/read_record_cubit.dart';
import 'package:komga_reader/user/views/record_cover.dart';

class BookHistoryCard extends StatefulWidget {
  final Book book;
  const BookHistoryCard({super.key, required this.book});

  @override
  State<BookHistoryCard> createState() => _BookHistoryCardState();
}

class _BookHistoryCardState extends State<BookHistoryCard> {
  final db = DriftDB.instance;
  late final _data = db.readRecordDao
      .intervals(null, null, db.owner, bookId: widget.book.id)
      .watch()
      .map((rows) => ReadingAnalysis(rows, null, DateTime.now()));
  late final _marks = db.readBookmarkDao.watchBook(widget.book.id);

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _data,
    builder: (context, snapshot) {
      final stats = snapshot.data;
      if (stats == null || stats.days.isEmpty) return const SizedBox.shrink();
      final colors = Theme.of(context).colorScheme;
      final dates = stats.days.keys.toList()..sort();
      final days = dates.reversed.take(28).toList().reversed;
      final peak = days.map((date) => stats.days[date]!.micros).reduce(math.max);
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: GlassSurface(
          ornament: Ornament.history,
          child: InkWell(
            onTap: () => context.push(Routes.bookHistory, extra: widget.book),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('阅读历程', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      ),
                      Text('查看全部', style: TextStyle(color: colors.primary, fontSize: 13)),
                      Icon(Icons.chevron_right_rounded, color: colors.primary, size: 18),
                    ],
                  ),
                  StreamBuilder(
                    stream: _marks,
                    builder: (_, marks) => Text(
                      [
                        readingDuration(stats.total.seconds),
                        '${dates.length} 天',
                        '${marks.data?.where((m) => m.kind == 'highlight').length ?? 0} 条划线',
                      ].join('  ·  '),
                      style: TextStyle(color: colors.primary, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (days.length > 1 && peak > 0)
                    Row(
                      spacing: 3,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final day in days)
                          Expanded(
                            child: Container(
                              height: 3 + 23 * stats.days[day]!.micros / peak,
                              decoration: BoxDecoration(
                                color: day == dates.last ? colors.primary : colors.primary.withValues(alpha: .32),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                      ],
                    ),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text('首次 ${dates.first.toDateString()}', style: Theme.of(context).textTheme.bodySmall),
                      Text('最近 ${dates.last.toDateString()}', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class BookHistoryPage extends StatefulWidget {
  final Book book;
  const BookHistoryPage({super.key, required this.book});

  @override
  State<BookHistoryPage> createState() => _BookHistoryPageState();
}

enum _Filter { all, reading, bookmark, highlight }

class _BookHistoryPageState extends State<BookHistoryPage> {
  final db = DriftDB.instance;
  late final _history = db.readRecordDao.watchBookHistory(widget.book.id).map((rows) {
    final items = <ReadRecordItem>[];
    for (final row in rows) {
      ReadRecordItem.append(items, row.record, widget.book.displayTitle, adjacent: row.adjacent);
    }
    final intervals = rows.map((row) {
      final r = row.record;
      return (
        bookId: r.bookId,
        start: r.startAt,
        end: r.endAt,
        countsPages: r.countType == ReadCountType.page,
        count: r.readCount,
        dailyDurationMicros: r.dailyDurationMicros,
      );
    });
    return (items: items, stats: ReadingAnalysis(intervals, null, DateTime.now()));
  });
  late final _marks = db.readBookmarkDao.watchBook(widget.book.id);
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        const TitleBar(title: '阅读历程'),
        Expanded(
          child: SafeArea(
            top: false,
            child: StreamBuilder(
              stream: _history,
              builder: (context, history) => StreamBuilder(
                stream: _marks,
                builder: (context, marks) {
                  if (history.hasError || marks.hasError) return const Center(child: Text('读取历程失败'));
                  if (!history.hasData || !marks.hasData) return const Center(child: LoadingBooks());
                  return _list(history.requireData.items, history.requireData.stats, marks.requireData);
                },
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _list(List<ReadRecordItem> items, ReadingAnalysis stats, List<ReadBookmark> marks) {
    final colors = Theme.of(context).colorScheme;
    final dates = stats.days.keys.toList()..sort();
    final events = <({DateTime date, Object value})>[
      if (_filter == _Filter.all || _filter == _Filter.reading)
        for (final item in items) (date: item.startAt, value: item),
      for (final mark in marks)
        if (_filter == _Filter.all || mark.kind == _filter.name) (date: mark.createdAt, value: mark),
    ]..sort((a, b) => b.date.compareTo(a.date));
    final sessions = items.fold<int>(0, (n, item) => n + item.sessions);
    return BackdropGroup(
      child: ListView.builder(
        key: ValueKey(_filter),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        itemCount: 2 + math.max(1, events.length),
        itemBuilder: (context, index) {
          if (index == 0) {
            return GlassSurface(
              padding: const EdgeInsets.all(16),
              ornament: Ornament.history,
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: SizedBox(width: 66, height: 94, child: RecordCover(widget.book.id)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        Text(
                          widget.book.displayTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        if (dates.isNotEmpty)
                          Text(
                            '${dates.first.toDateString()} — ${dates.last.toDateString()}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        Text(
                          [
                            readingDuration(stats.total.seconds),
                            '${dates.length} 天',
                            if (sessions > 0) '$sessions 次',
                          ].join(' · '),
                          style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          if (index == 1) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: PanelOptions(
                value: _filter,
                labels: const {_Filter.all: '全部', _Filter.reading: '阅读', _Filter.bookmark: '书签', _Filter.highlight: '划线'},
                onChanged: (filter) => setState(() => _filter = filter),
              ),
            );
          }
          if (events.isEmpty) return const CommonEmptyView(hintText: '暂无相关记录');
          final i = index - 2;
          final event = events[i];
          final first = i == 0 || !DateUtils.isSameDay(event.date, events[i - 1].date);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (first)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, top: 8),
                  child: BookSectionHeading(event.date.toDateString(), ornament: Ornament.calendar),
                ),
              _entry(event.value, items),
            ],
          );
        },
      ),
    );
  }

  Widget _entry(Object event, List<ReadRecordItem> items) {
    final colors = Theme.of(context).colorScheme;
    final book = widget.book;
    final reading = event is ReadRecordItem ? event : null;
    final mark = event is ReadBookmark ? event : null;
    final saved = mark?.kind == 'bookmark';
    final icon = switch (BookTheme.of(context)) {
      _ when saved => Icons.bookmark_outline,
      _ when mark != null => Icons.format_quote_rounded,
      BookTheme.jade => Icons.water_drop_outlined,
      BookTheme.orrery => Icons.auto_awesome_outlined,
      BookTheme.petal => Icons.local_florist_outlined,
      BookTheme.tide => Icons.waves_rounded,
      BookTheme.folio => Icons.menu_book_rounded,
      BookTheme.seasons => Icons.eco_outlined,
      BookTheme.lantern => Icons.lightbulb_outline,
      BookTheme.plain => Icons.circle,
    };
    final label = reading != null
        ? [
            if (reading == items.last) reading.daily ? '最早记录' : '首次阅读',
            if (reading == items.first && items.length > 1) '最近阅读',
            reading.time,
            readingDuration(reading.durationSeconds),
            if (reading.sessions > 1) '${reading.sessions} 次',
          ].join(' · ')
        : '${TimeOfDay.fromDateTime(mark!.createdAt).format(context)} · ${saved ? '书签' : '划线'}';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Stack(
              alignment: Alignment.center,
              children: [
                VerticalDivider(width: 1, color: colors.primary.withValues(alpha: .28)),
                CircleAvatar(
                  radius: 15,
                  backgroundColor: colors.primaryContainer,
                  child: Icon(icon, size: icon == Icons.circle ? 8 : 17, color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassSurface(
                radius: 14,
                child: InkWell(
                  onTap: reading?.daily == true
                      ? null
                      : () => BookAgent.instance.openReader(
                          context,
                          bookId: book.id,
                          book: book,
                          incognito: true,
                          bookmark: mark,
                          history: reading?.last,
                        ),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 5,
                      children: [
                        Text(
                          label,
                          style: TextStyle(color: colors.primary, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        Text(reading?.positions ?? mark!.content, maxLines: 4, overflow: TextOverflow.ellipsis),
                        if (reading != null && reading.readCount > 0)
                          Text('${reading.readCount} ${reading.countType.unit}', style: Theme.of(context).textTheme.bodySmall),
                        if (mark?.kind == 'highlight' && mark?.positionName != null)
                          Text(mark!.positionName!, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
