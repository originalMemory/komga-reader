import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/common/model/reading_days.dart';

class ReadingWeek extends StatefulWidget {
  const ReadingWeek({super.key});

  @override
  State<ReadingWeek> createState() => _ReadingWeekState();
}

class _ReadingWeekState extends State<ReadingWeek> {
  late List<DateTime> _dates;
  final _dao = DriftDB.instance.readRecordDao;
  late Timer _midnight;
  int _selected = 6;

  @override
  void initState() {
    super.initState();
    _setWeek();
  }

  void _setWeek() {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1);
    _dates = List.generate(7, (i) => DateTime(now.year, now.month, now.day - 6 + i));
    _midnight = Timer(end.difference(now), () => setState(_setWeek));
  }

  @override
  void dispose() {
    _midnight.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    return GlassSurface(
      ornament: lantern ? null : Ornament.week,
      radius: 20,
      child: Padding(
        padding: lantern ? const EdgeInsets.only(bottom: 6) : const EdgeInsets.fromLTRB(18, 18, 18, 6),
        child: Column(
          children: [
            StreamBuilder(
              stream: _dao.watchMonth(_dates.last),
              builder: (context, current) {
                if (_dates.first.month == _dates.last.month) return _buildWeek(current);
                return StreamBuilder(
                  stream: _dao.watchMonth(_dates.first),
                  builder: (context, previous) => _buildWeek(current, previous),
                );
              },
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            TextButton.icon(
              onPressed: () => context.push(Routes.readingAnalysis),
              icon: const Icon(Icons.chevron_right_rounded),
              iconAlignment: IconAlignment.end,
              label: const Text('详细分析'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeek(AsyncSnapshot<ReadingDays> current, [AsyncSnapshot<ReadingDays>? previous]) {
    final lantern = BookTheme.of(context) == BookTheme.lantern;
    final failed = current.hasError || previous?.hasError == true;
    if (failed || !current.hasData || previous?.hasData == false) {
      final status = failed ? const Text('读取统计失败') : const Center(child: LoadingBooks());
      if (!lantern) return status;
      // 幽灯把标题合进了统计卡，数据未就绪时也要保留页面标题。
      return Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          spacing: 12,
          children: [const BookSectionHeading('阅读足迹', ornament: Ornament.history), status],
        ),
      );
    }
    final colors = Theme.of(context).colorScheme;
    final week = [for (final date in _dates) current.data![date] ?? previous?.data?[date] ?? const <DailyBook>[]];
    final times = [for (final books in week) books.fold(0, (sum, book) => sum + book.durationSeconds)];
    final total = times.fold(0, (sum, value) => sum + value);
    final max = times.reduce((a, b) => a > b ? a : b);
    final count = {
      for (final books in week)
        for (final book in books) book.bookId,
    }.length;
    final selected = _dates[_selected];
    final days = week.where((books) => books.isNotEmpty).length;
    final trend = OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: [
        const Text('阅读趋势', style: TextStyle(fontWeight: FontWeight.w600)),
        UiMotion.swap(
          context,
          (_selected, times[_selected]),
          Text(
            '${_selected == 6 ? '今天' : '${selected.month}月${selected.day}日'} · ${readingDuration(times[_selected])}',
            style: TextStyle(fontSize: 12, color: colors.primary),
          ),
        ),
      ],
    );
    final selectedBar = lantern ? const Color(0xffe6a23c) : colors.primary;
    final otherBar = lantern ? Color(colors.brightness == Brightness.dark ? 0xff648577 : 0xff90ab99) : colors.primaryContainer;
    final chart = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, day) in _dates.indexed)
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selected = i),
              borderRadius: BorderRadius.circular(10),
              child: Semantics(
                label: readingDuration(times[i]),
                selected: i == _selected,
                child: Column(
                  children: [
                    SizedBox(
                      height: 72,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: AnimatedContainer(
                          duration: UiMotion.of(context, UiMotion.enter),
                          curve: Curves.easeOut,
                          width: 19,
                          height: max == 0 ? 4 : 4 + 68 * times[i] / max,
                          decoration: BoxDecoration(
                            color: i == _selected ? selectedBar : otherBar,
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          i == 6 ? '今天' : '${day.month}/${day.day}',
                          style: TextStyle(fontSize: 11, color: i == _selected ? colors.primary : colors.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
    if (lantern) {
      return _LanternWeek(total: readingDuration(total), count: count, days: days, trend: trend, chart: chart);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(flex: 2, child: _metric('阅读时长', readingDuration(total))),
            Expanded(child: _metric('读过', '$count 本')),
            Expanded(child: _metric('阅读天数', '$days 天')),
          ],
        ),
        const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider()),
        trend,
        const SizedBox(height: 12),
        chart,
      ],
    );
  }

  Widget _metric(String label, String value) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: colors.onSurface),
          ),
        ),
      ],
    );
  }
}

class _LanternWeek extends StatelessWidget {
  final String total;
  final int count, days;
  final Widget trend, chart;
  const _LanternWeek({required this.total, required this.count, required this.days, required this.trend, required this.chart});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final paper = Color(dark ? 0xff12362d : 0xfff4efda);
    return LayoutBuilder(
      builder: (context, box) {
        // 只在七个日期都能点选的宽度下把图表收进画面左侧。
        final wide = box.maxWidth >= 548 && MediaQuery.textScalerOf(context).scale(12) <= 14;
        return Column(
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: paper,
                image: DecorationImage(
                  image: AssetImage('assets/bg/lantern-week-${dark ? "night" : "day"}.webp'),
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [paper, paper.withAlpha(215), paper.withAlpha(0)],
                    stops: const [0, .48, .63],
                  ),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: .55,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('阅读足迹', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
                      const SizedBox(height: 4),
                      const Text('最近七天', style: TextStyle(fontSize: 13)),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(total, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                      ),
                      if (wide) ...[const SizedBox(height: 12), chart],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(spacing: 24, children: [Text('读过 $count 本'), Text('阅读天数 $days 天')]),
                  const SizedBox(height: 12),
                  trend,
                  if (!wide) ...[const SizedBox(height: 12), chart],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
