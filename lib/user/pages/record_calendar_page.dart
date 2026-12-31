import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/browse/views/komga_thumb_view.dart';
import 'package:komga_reader/user/views/record_cover.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:flutter_custom_calendar/flutter_custom_calendar.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/extension/widget_extension.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/model/reading_days.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/common/ui/title_bar.dart';

class RecordCalendarPage extends StatefulWidget {
  const RecordCalendarPage({super.key});

  @override
  State<StatefulWidget> createState() => _RecordCalendarPageState();
}

class _RecordCalendarPageState extends PageState<RecordCalendarPage> {
  late final CalendarController _controller;
  final _dao = DriftDB.instance.readRecordDao;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final minYear = 2025;
    final maxDay = DateTime(now.year, now.month + 1, 0);
    _controller = CalendarController(
      minYear: minYear,
      minYearMonth: 1,
      maxYear: maxDay.year,
      maxYearMonth: maxDay.month,
      selectDateModel: DateModel.fromDateTime(DateTime.now()),
      showMode: CalendarShowMode.YearList,
      selectMode: CalendarSelectedMode.SingleSelect,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width.clamp(0.0, 700.0);
    return Scaffold(
      body: Column(
        children: [
          const TitleBar(title: '阅读日历'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: SizedBox(
                  width: width,
                  child: CalendarViewWidget.build(
                    controller: _controller,
                    verticalSpacing: 6,
                    itemWidth: width / 7,
                    itemHeight: width / 7 * 1.48,
                    weekBarItemWidgetBuilder: () => CustomWeekBar(),
                    dayWidgetBuilder: (day) {
                      if (!day.isCurrentMonth) return const SizedBox.shrink();
                      final date = day.getDateTime();
                      return StreamBuilder(
                        stream: _dao.watchMonth(date),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) return const Icon(Icons.error_outline);
                          return _day(day, snapshot.data?[date] ?? const []);
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _day(DateModel day, List<DailyBook> records) {
    final today = day.isEqualWithDateTime(DateTime.now());
    final active = records.isNotEmpty;
    final seconds = records.fold(0, (sum, r) => sum + r.durationSeconds);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: today ? BorderSide(color: colorScheme.primary.withValues(alpha: .68)) : BorderSide.none,
        ),
        color: today ? colorScheme.primaryContainer : (active ? colorScheme.cardTint : colorScheme.cardFill),
        child: InkWell(
          onTap: active ? () => showReadingDay(context, day.getDateTime(), records) : null,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${day.day}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: today || active ? FontWeight.bold : FontWeight.normal,
                          color: today ? colorScheme.onPrimaryContainer : colorScheme.onSurface,
                        ),
                      ),
                      if (active)
                        Text('  ${day.lunarDayString}', style: TextStyle(fontSize: 10, color: colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: active
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          RecordCover(records.first.bookId),
                          if (records.length > 1) CoverBadge('+${records.length - 1}', compact: true),
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.only(top: 9, bottom: 2),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.black87],
                                ),
                              ),
                              child: Text(
                                seconds < 60 ? '<1分' : '${seconds ~/ 60}分',
                                style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Center(
                        child: Text(
                          day.lunarDayString,
                          maxLines: 1,
                          style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showReadingDay(BuildContext context, DateTime day, List<DailyBook> records) async {
  final total = records.fold(0, (sum, item) => sum + item.durationSeconds);
  final books = await DriftDB.instance.bookInfoDao.getByBookIds(records.map((book) => book.bookId));
  if (!context.mounted) return;
  final colorScheme = Theme.of(context).colorScheme;
  final alignment = ReaderPanel.quickAlignment;
  // 当天书单使用同一 Navigator 的透明页面，让 Hero 能找到实际点击的封面。
  final duration = UiMotion.of(context, UiMotion.standard);
  await Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black38,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: duration,
      reverseTransitionDuration: UiMotion.of(context, UiMotion.quick),
      transitionsBuilder: (_, animation, _, child) {
        final fade = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: Tween(begin: Offset(0, alignment == Alignment.bottomCenter ? .18 : .03), end: Offset.zero).animate(fade),
            child: child,
          ),
        );
      },
      pageBuilder: (panel, _, _) => Align(
        alignment: alignment,
        child: ReaderPanel(
          alignment: alignment,
          onClose: () => Navigator.pop(panel),
          title: '${day.month}月${day.day}日',
          icon: Icons.calendar_today_outlined,
          action: Text('${records.length} 本 · ${readingDuration(total)}', style: TextStyle(color: colorScheme.primary)),
          child: ListView.separated(
            separatorBuilder: (_, _) => const Divider(indent: 72, endIndent: 18),
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: records.length,
            itemBuilder: (_, i) {
              final record = records[i];
              final heroTag = 'record_calendar_item_${record.bookId}';
              return ListTile(
                leading: RecordCover(record.bookId, heroTag: heroTag, radius: 5).sizedBox(width: 40, height: 56),
                title: Text(books[record.bookId]?.displayTitle ?? '未知图书', maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(readingDuration(record.durationSeconds)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => RecordCover.openBook(panel, record.bookId, heroTag),
                onLongPress: () {
                  Navigator.pop(panel);
                  BookAgent.instance.openReader(context, bookId: record.bookId, incognito: false);
                },
              );
            },
          ),
        ),
      ),
    ),
  );
}

class CustomWeekBar extends BaseWeekBar {
  const CustomWeekBar({super.key});

  @override
  Widget getWeekBarItem(int index) {
    return SizedBox(
      height: 36,
      child: Center(
        child: Text(CalendarConstants.WEEK_LIST[index], style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
