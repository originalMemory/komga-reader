import 'package:komga_reader/common/platform_value.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/user/views/reading_week.dart';
import 'package:komga_reader/user/pages/annual_report_page.dart';

class FootprintsPage extends StatelessWidget {
  const FootprintsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final wide = isDesktop ? size.width >= 1190 : isTablet(size) && size.width >= 900;
    const gap = 12.0;
    final overview = <Widget>[
      if (BookTheme.of(context) != BookTheme.lantern)
        const LandscapeBanner('阅读足迹', subtitle: '最近七天', ornament: Ornament.footprints),
      const ReadingWeek(),
      const AnnualReportEntry(),
    ];
    final links = <Widget>[
      for (final (icon, title, subtitle, path, ornament, background, foreground) in [
        (
          Icons.format_quote_rounded,
          '阅读摘录',
          '跨书查找书签和划线，返回原文或导出',
          Routes.readingExcerpts,
          Ornament.history,
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
        (
          Icons.history_rounded,
          '阅读记录',
          '按时间查看读过的书和阅读时长',
          Routes.readRecord,
          Ornament.history,
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
        (
          Icons.calendar_month_outlined,
          '阅读日历',
          '按日期回顾每天读过的书',
          Routes.recordCalendar,
          Ornament.calendar,
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
        (
          Icons.download_for_offline_outlined,
          '本地图书',
          '阅读和管理已下载的图书',
          Routes.localBook,
          Ornament.local,
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
      ])
        GlassSurface(
          ornament: ornament,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: CircleAvatar(backgroundColor: background, foregroundColor: foreground, child: Icon(icon)),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            onTap: () => context.push(path),
          ),
        ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 1120 : 640),
            child: BackdropGroup(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: Column(spacing: gap, children: overview)),
                        const SizedBox(width: 28),
                        Expanded(
                          flex: 5,
                          child: Column(
                            spacing: gap,
                            children: [const BookSectionHeading('阅读管理', ornament: Ornament.library), ...links],
                          ),
                        ),
                      ],
                    )
                  else
                    Column(spacing: gap, children: [...overview, ...links]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
