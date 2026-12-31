import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_custom_calendar/utils/LogUtil.dart';

import 'flutter_custom_calendar.dart';

/// 配置信息类
class CalendarConfiguration {
  /// 默认是单选,可以配置为MODE_SINGLE_SELECT，MODE_MULTI_SELECT
  CalendarSelectedMode selectMode;

  /// 展示模式
  CalendarShowMode showMode;

  /// 日历显示的最小年份
  int minYear;

  /// 日历显示最大年份
  int maxYear;

  // 日历显示的最小年份的月份
  int minYearMonth;

  // 日历显示的最大年份的月份
  int maxYearMonth;

  //日历显示的当前的年份
  int nowYear;

  //日历显示的当前的月份
  int nowMonth;

  //可操作的范围设置,比如点击选择
  DateModel minSelectDate;
  DateModel maxSelectDate;

  DateModel? selectDateModel; //默认被选中的item，用于单选
  HashSet<DateModel> defaultSelectedDateList; //默认被选中的日期set，用于多选
  int maxMultiSelectCount; //多选，最多选多少个
  Map<DateModel, Object>? extraDataMap = new Map(); //自定义额外的数据

  /// UI绘制方面的绘制
  double verticalSpacing = 0.0; //日历item之间的竖直方向间距，默认10

  //支持自定义绘制
  DayWidgetBuilder? dayWidgetBuilder; //创建日历item
  WeekBarItemWidgetBuilder? weekBarItemWidgetBuilder; //创建顶部的weekBar

  /// 点击选择事件
  OnCalendarSelect? calendarSelect;

  /// 点击取消选择事件
  OnCalendarSelect? unCalendarSelect;

  /// 多选超出指定范围
  OnMultiSelectOutOfRange? multiSelectOutOfRange;

  /// 多出超出限制个数
  OnMultiSelectOutOfSize? multiSelectOutOfSize;

  /// 月份切换事件
  List<OnMonthChange> monthChangeListeners = [];

  /// 周切换事件
  List<OnWeekChange> weekChangeListeners = [];

  /// 月份列表
  List<DateModel> monthList = [];

  /// 星期列表
  List<DateModel> weekList = [];

  /// 月份controller
  PageController? monthController;

  /// 星期controller
  PageController? weekController;

  /// 首日偏移量 first day offset
  /// first day = (first day of month or week) + offset
  final int offset;

  CalendarConfiguration({
    required this.selectMode,
    required this.minYear,
    required this.maxYear,
    required this.minYearMonth,
    required this.maxYearMonth,
    required this.nowYear,
    required this.nowMonth,
    required this.minSelectDate,
    required this.maxSelectDate,
    required this.defaultSelectedDateList,
    required this.maxMultiSelectCount,
    required this.offset,
    this.selectDateModel,
    this.extraDataMap,
    this.showMode = CalendarShowMode.OnlyMonth,
  }) {
    if (showMode != CalendarShowMode.OnlyWeek) {
      //初始化pageController,initialPage默认是当前时间对于的页面
      int initialPage = 0;
      int nowMonthIndex = 0;
      monthList.clear();
      for (int year = minYear; year <= maxYear; year++) {
        for (int month = 1; month <= 12; month++) {
          if (year == minYear && month < minYearMonth) {
            continue;
          }
          if (year == maxYear && month > maxYearMonth) {
            continue;
          }
          DateModel dateModel = new DateModel(year, month, 1);

          if (year == nowYear && month == nowMonth) {
            initialPage = nowMonthIndex;
          }
          monthList.add(dateModel);
          nowMonthIndex++;
        }
      }
      monthController = PageController(initialPage: initialPage, keepPage: true);
      LogUtil.log(
        tag: runtimeType,
        message: "初始化月份视图的信息:一共有${monthList.length}个月，initialPage为$initialPage",
      );
    }

    if (showMode != CalendarShowMode.OnlyMonth) {
      //计算一共多少周
      //计算方法：第一天是周几，最后一天是周几，中间的天数/7后加上2就是结果了
      int initialWeekPage = 0;
      weekList.clear();
      //如果没有配置当前时间，设置成当前的时间
      if (nowYear == -1 || nowMonth == -1) {
        nowYear = DateTime.now().year;
        nowMonth = DateTime.now().month;
      }
      int nowDay = 15; // 默认月中
      // 如果设置了 默认选择的时间 就取默认选择的时间天数，否则为当前时间
      DateModel currentModel =
          selectDateModel ?? defaultSelectedDateList.firstOrNull ?? DateModel.fromDateTime(DateTime.now());
      nowDay = currentModel.day;
      DateTime nowTime = new DateTime(nowYear, nowMonth, nowDay);
      DateTime firstDayOfMonth = DateTime(minYear, minYearMonth, 1);
      //计算第一个星期的第一天的日期
      DateTime firstWeekDate = firstDayOfMonth.add(Duration(days: -(firstDayOfMonth.weekday - 1)));

      DateTime lastDay = DateTime(maxYear, maxYearMonth, DateUtil.getMonthDaysCount(maxYear, maxYearMonth));
      int temp = -1;
      for (DateTime dateTime = firstWeekDate; !dateTime.isAfter(lastDay); dateTime = dateTime.add(Duration(days: 7))) {
        DateModel dateModel = DateModel.fromDateTime(dateTime);
        weekList.add(dateModel);
        if (nowTime.isAfter(dateTime)) {
          temp++;
        }
      }
      initialWeekPage = temp;
      LogUtil.log(tag: runtimeType, message: "初始化星期视图的信息:一共有${weekList.length}个星期，initialPage为$initialWeekPage");
      weekController = new PageController(initialPage: initialWeekPage);
    }
  }

  @override
  String toString() {
    return 'CalendarConfiguration{selectMode: $selectMode, minYear: $minYear, maxYear: $maxYear, minYearMonth: $minYearMonth, maxYearMonth: $maxYearMonth, nowYear: $nowYear, nowMonth: $nowMonth, minSelectDay: ${minSelectDate.toString()}, maxSelectDate: ${maxSelectDate.toString()}, defaultSelectedDateList: $defaultSelectedDateList, maxMultiSelectCount: $maxMultiSelectCount, extraDataMap: $extraDataMap, monthList: $monthList, weekList: $weekList, monthController: $monthController, weekController: $weekController}';
  }
}
