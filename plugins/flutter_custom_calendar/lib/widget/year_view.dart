import 'package:material_ui/material_ui.dart';
import 'package:flutter_custom_calendar/flutter_custom_calendar.dart';
import 'package:flutter_custom_calendar/widget/month_view.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// @author wuhoubo
/// @createdOn 2021/09/13
/// @desc 年视图页面
class YearView extends StatelessWidget {
  final double itemHeight;
  final WeekBarItemWidgetBuilder weekBarItemWidgetBuilder;

  const YearView({Key? key, required this.itemHeight, required this.weekBarItemWidgetBuilder}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CalendarProvider>(context, listen: false);
    final configuration = provider.configuration;
    final date = provider.selectDateModel ?? DateModel.fromDateTime(DateTime.now());
    final index = configuration.monthList.indexWhere((month) => month.year == date.year && month.month == date.month);
    return Column(
      children: [
        weekBarItemWidgetBuilder(),
        Expanded(
          child: ScrollablePositionedList.builder(
            addAutomaticKeepAlives: false,
            initialScrollIndex: index < 0 ? 0 : index,
            itemCount: configuration.monthList.length,
            itemBuilder: (context, index) {
              final DateModel dateModel = configuration.monthList[index];
              final rows = DateUtil.getMonthViewLineCount(dateModel.year, dateModel.month, configuration.offset);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(left: 16, top: 16),
                    child: Text(
                      "${dateModel.year}年${dateModel.month}月",
                      style: TextStyle(fontSize: 20),
                    ),
                  ),
                  SizedBox(
                    height: itemHeight * rows + configuration.verticalSpacing * (rows - 1),
                    child: MonthView(
                      configuration: configuration,
                      year: dateModel.year,
                      month: dateModel.month,
                      itemHeight: itemHeight,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Divider(height: 1),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
