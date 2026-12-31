import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import 'flutter_custom_calendar.dart';
import 'utils/LogUtil.dart';

/// 利用controller来控制视图

class CalendarController {
  static const Set<DateTime> EMPTY_SET = {};
  static const Map<DateModel, Object> EMPTY_MAP = {};
  static const Duration DEFAULT_DURATION = const Duration(milliseconds: 500);

  late CalendarProvider provider;

  /// 下面的信息不是配置的
  List<DateModel> get monthList => provider.configuration.monthList;

  List<DateModel> get weekList => provider.configuration.weekList;

  CalendarController({
    CalendarSelectedMode selectMode = CalendarSelectedMode.SingleSelect,
    CalendarShowMode showMode = CalendarShowMode.OnlyMonth,
    int minYear = 1971,
    int maxYear = 2055,
    int minYearMonth = 1,
    int maxYearMonth = 12,
    int? nowYear,
    int? nowMonth,
    int minSelectYear = 1971,
    int minSelectMonth = 1,
    int minSelectDay = 1,
    int maxSelectYear = 2055,
    int maxSelectMonth = 12,
    int maxSelectDay = 30,
    Set<DateTime> selectedDateTimeList = EMPTY_SET, //多选模式下，默认选中的item列表
    DateModel? selectDateModel, //单选模式下，默认选中的item
    int maxMultiSelectCount = 9999,
    Map<DateModel, Object> extraDataMap = EMPTY_MAP,
    int offset = 0, // 首日偏移量
  }) {
    assert(offset >= 0 && offset <= 6);
    LogUtil.log(tag: runtimeType, message: "init provider.configuration");
    provider = CalendarProvider(CalendarConfiguration(
      selectMode: selectMode,
      showMode: showMode,
      minYear: minYear,
      maxYear: maxYear,
      maxYearMonth: maxYearMonth,
      nowYear: nowYear ?? DateTime.now().year,
      nowMonth: nowMonth ?? DateTime.now().month,
      minSelectDate: DateModel.fromDateTime(DateTime(minSelectYear, minSelectMonth, minSelectDay)),
      maxSelectDate: DateModel.fromDateTime(DateTime(maxSelectYear, maxSelectMonth, maxSelectDay)),
      minYearMonth: minYearMonth,
      extraDataMap: extraDataMap,
      maxMultiSelectCount: maxMultiSelectCount,
      selectDateModel: selectDateModel,
      offset: offset,
      defaultSelectedDateList: HashSet.from(selectedDateTimeList.map((e) => DateModel.fromDateTime(e))),
    ));

    //将默认选中的数据，放到provider中
    provider.selectDateModel = provider.configuration.selectDateModel;
    provider.selectedDateList = provider.configuration.defaultSelectedDateList;

    LogUtil.log(
        tag: runtimeType,
        message: "start:${DateModel.fromDateTime(DateTime(
          minYear,
          minYearMonth,
        ))},end:${DateModel.fromDateTime(DateTime(
          maxYear,
          maxYearMonth,
        ))}");
  }

  void weekAndMonthViewChange(CalendarShowMode showMode) {
    provider.expandStatus.value = showMode == CalendarShowMode.OnlyMonth;
  }

  //周视图切换
  void addWeekChangeListener(OnWeekChange listener) {
    provider.configuration.weekChangeListeners.add(listener);
  }

  //月份切换监听
  void addMonthChangeListener(OnMonthChange listener) {
    provider.configuration.monthChangeListeners.add(listener);
  }

  //点击选择监听
  void addOnCalendarSelectListener(OnCalendarSelect listener) {
    provider.configuration.calendarSelect = listener;
  }

  //点击选择取消监听
  void addOnCalendarUnSelectListener(OnCalendarUnSelect listener) {
    provider.configuration.unCalendarSelect = listener;
  }

  //多选超出指定范围
  void addOnMultiSelectOutOfRangeListener(OnMultiSelectOutOfRange listener) {
    provider.configuration.multiSelectOutOfRange = listener;
  }

  //多选超出限制个数
  void addOnMultiSelectOutOfSizeListener(OnMultiSelectOutOfSize listener) {
    provider.configuration.multiSelectOutOfSize = listener;
  }

  //切换展开状态
  void toggleExpandStatus() {
    provider.expandStatus.value = !provider.expandStatus.value;
    LogUtil.log(tag: runtimeType, message: "toggleExpandStatus：${provider.expandStatus.value}");
  }

  //监听展开变化
  void addExpandChangeListener(ValueChanged<bool> expandChange) {
    provider.expandStatus.addListener(() {
      expandChange(provider.expandStatus.value);
    });
  }

  //可以动态修改extraDataMap
  void changeExtraData(Map<DateModel, Object> newMap) {
    provider.configuration.extraDataMap = newMap;
    provider.generation.value++;
  }

  //可以动态修改默认选中的item。
  void changeDefaultSelectedDateList(Set<DateModel> defaultSelectedDateList) {
    provider.configuration.defaultSelectedDateList = defaultSelectedDateList as HashSet<DateModel>;
    provider.generation.value++;
  }

  //可以动态修改默认选中的item
  void changeDefaultSelectedDateModel(DateModel dateModel) {
    provider.selectDateModel = dateModel;
    provider.generation.value++;
  }

  /// 月份或者星期的上一页
  Future<bool> previousPage() async {
    if (provider.expandStatus.value == true) {
      //月视图
      int currentIndex = provider.configuration.monthController?.page?.toInt() ?? 0;
      if (currentIndex == 0) {
        return false;
      } else {
        provider.configuration.monthController?.previousPage(duration: DEFAULT_DURATION, curve: Curves.ease);
        provider.configuration.monthChangeListeners.forEach((listener) {
          var previousMonth = monthList[currentIndex - 1];
          listener(previousMonth.year, previousMonth.month);
        });
        var curMonth = monthList[currentIndex];
        DateModel temp = new DateModel(curMonth.year, curMonth.month, curMonth.day + 14);
        provider.lastClickDateModel = temp;
        return true;
      }
    } else {
      //周视图
      int currentIndex = provider.configuration.weekController?.page?.toInt() ?? 0;
      if (currentIndex == 0) {
        return false;
      } else {
        provider.configuration.weekController?.previousPage(duration: DEFAULT_DURATION, curve: Curves.ease);
        return true;
      }
    }
  }

  /// 月份或者星期的下一页
  /// true：成功
  /// false:是最后一页
  Future<bool> nextPage() async {
    if (provider.expandStatus.value == true) {
      //月视图
      int? currentIndex = provider.configuration.monthController?.page?.toInt();
      if (currentIndex == null) return false;
      if (monthList.length - 1 == currentIndex) {
        return false;
      } else {
        provider.configuration.monthController?.nextPage(duration: DEFAULT_DURATION, curve: Curves.ease);
        provider.configuration.monthChangeListeners.forEach((listener) {
          var nextMonth = monthList[currentIndex + 1];
          listener(nextMonth.year, nextMonth.month);
        });

        var curMonth = monthList[currentIndex];
        DateModel temp = new DateModel(curMonth.year, curMonth.month, curMonth.day + 14);
        provider.lastClickDateModel = temp;
        return true;
      }
    } else {
      //周视图
      int? currentIndex = provider.configuration.weekController?.page?.toInt();
      if (currentIndex == null) return false;
      if (weekList.length - 1 == currentIndex) {
        return false;
      } else {
        provider.configuration.weekController?.nextPage(duration: DEFAULT_DURATION, curve: Curves.ease);
        return true;
      }
    }
  }

  //跳转到指定日期
  void moveToCalendar(
    int year,
    int month, {
    bool needAnimation = false,
    Duration duration = const Duration(milliseconds: 500),
    Curve curve = Curves.ease,
  }) {
    if (provider.expandStatus.value == true) {
      DateModel dateModel = DateModel.fromDateTime(DateTime(year, month, 1));
      //计算目标索引
      int targetPage = monthList.indexOf(dateModel);
      if (targetPage == -1) {
        return;
      }
      if (provider.configuration.monthController?.hasClients == false) {
        return;
      }
      if (needAnimation) {
        provider.configuration.monthController?.animateToPage(targetPage, duration: duration, curve: curve);
      } else {
        provider.configuration.monthController?.jumpToPage(targetPage);
      }
    } else {
      DateModel dateModel = DateModel.fromDateTime(DateTime(year, month, 1));
      //计算目标索引
      int targetPage = 0;
      for (int i = 0; i < weekList.length - 1; i++) {
        DateModel first = weekList[i];
        DateModel next = weekList[i + 1];
        if (!first.isAfter(dateModel) && next.isAfter(dateModel)) {
          targetPage = i;
          return;
        }
      }
      if (provider.configuration.weekController?.hasClients == false) {
        return;
      }
      if (needAnimation) {
        provider.configuration.weekController?.animateToPage(targetPage, duration: duration, curve: curve);
      } else {
        provider.configuration.weekController?.jumpToPage(targetPage);
      }
    }
  }

  //切换到下一年
  void moveToNextYear({
    bool needAnimation = false,
    Duration duration = const Duration(milliseconds: 500),
    Curve curve = Curves.ease,
  }) {
    final monthPage = provider.configuration.monthController?.page;
    if (monthPage == null) return;
    DateTime targetDateTime = monthList[monthPage.toInt() + 12].getDateTime();
    moveToCalendar(
      targetDateTime.year,
      targetDateTime.month,
      needAnimation: needAnimation,
      duration: duration,
      curve: curve,
    );
  }

  //切换到上一年
  void moveToPreviousYear({
    bool needAnimation = false,
    Duration duration = const Duration(milliseconds: 500),
    Curve curve = Curves.ease,
  }) {
    final monthPage = provider.configuration.monthController?.page;
    if (monthPage == null) return;
    DateTime targetDateTime = monthList[monthPage.toInt() - 12].getDateTime();
    moveToCalendar(
      targetDateTime.year,
      targetDateTime.month,
      needAnimation: needAnimation,
      duration: duration,
      curve: curve,
    );
  }

  //切换到下一个月份,
  void moveToNextMonth(
      {bool needAnimation = false, Duration duration = const Duration(milliseconds: 500), Curve curve = Curves.ease}) {
    //    如果当前显示的是周视图的话，需要计算出第一个月的index后，调用weekController
    if (provider.expandStatus.value == false) {
      final weekPage = provider.configuration.weekController?.page?.toInt();
      if (weekPage == null) return;
      int? currentMonth = weekList[weekPage].month;
      for (int i = weekPage; i < weekList.length; i++) {
        if (weekList[i].month != currentMonth) {
          provider.configuration.weekController?.jumpToPage(i);
          break;
        }
      }
      return;
    }

    final monthPage = provider.configuration.monthController?.page;
    if (monthPage == null) return;
    if ((monthPage + 1) >= monthList.length) {
      LogUtil.log(tag: runtimeType, message: "moveToNextMonth：当前是最后一个月份");
      return;
    }
    DateTime targetDateTime = monthList[monthPage.toInt() + 1].getDateTime();
    moveToCalendar(
      targetDateTime.year,
      targetDateTime.month,
      needAnimation: needAnimation,
      duration: duration,
      curve: curve,
    );
  }

  //切换到上一个月份
  void moveToPreviousMonth(
      {bool needAnimation = false, Duration duration = const Duration(milliseconds: 500), Curve curve = Curves.ease}) {
    //    如果当前显示的是周视图的话，需要计算出第一个月的index后，调用weekController
    if (provider.expandStatus.value == false) {
      final weekPage = provider.configuration.weekController?.page?.toInt();
      if (weekPage == null) return;
      int currentMonth = weekList[weekPage].month;
      for (int i = weekPage; i >= 0; i--) {
        if (weekList[i].month != currentMonth &&
            weekList[i].isAfter(DateModel.fromDateTime(DateTime(
              provider.configuration.minYear,
              provider.configuration.minYearMonth,
            )))) {
          provider.configuration.weekController?.jumpToPage(i);
          break;
        }
      }
      return;
    }

    final monthPage = provider.configuration.monthController?.page?.toInt();
    if (monthPage == null) return;
    if (monthPage == 0) {
      LogUtil.log(tag: runtimeType, message: "moveToPreviousMonth：当前是第一个月份");
      return;
    }
    DateTime targetDateTime = monthList[monthPage - 1].getDateTime();
    moveToCalendar(
      targetDateTime.year,
      targetDateTime.month,
      needAnimation: needAnimation,
      duration: duration,
      curve: curve,
    );
  }

  // 获取当前的月份
  DateModel getCurrentMonth() {
    final monthPage = provider.configuration.monthController?.page;
    if (monthPage != null) {
      return monthList[monthPage.toInt()];
    }
    final weekPage = provider.configuration.weekController?.page;
    if (weekPage != null) {
      return weekList[weekPage.toInt()];
    }
    return DateModel.fromDateTime(DateTime.now());
  }

  //获取被选中的日期,多选
  Set<DateModel?>? getMultiSelectCalendar() {
    return provider.selectedDateList;
  }

  //获取被选中的日期，单选
  DateModel? getSingleSelectCalendar() {
    return provider.selectDateModel;
  }

  //清除数据
  void clearData() {
    monthList.clear();
    weekList.clear();
    provider.clearData();
    provider.configuration.weekChangeListeners.clear();
    provider.configuration.monthChangeListeners.clear();
  }
}

/// 默认的weekBar
Widget defaultWeekBarWidget() {
  return const DefaultWeekBar();
}

/// 使用canvas绘制item
Widget defaultCustomDayWidget(DateModel dateModel) {
  return DefaultCustomDayWidget(
    dateModel,
  );
}

/// 使用组合widget的方式构造item
Widget defaultCombineDayWidget(DateModel dateModel) {
  return new DefaultCombineDayWidget(
    dateModel,
  );
}

/// 判断是否在范围内，不在范围内的话，可以置灰
bool defaultInRange(DateModel dateModel) {
  return true;
}

/// 周视图切换
typedef void OnWeekChange(int year, int month);

/// 月份切换事件
typedef void OnMonthChange(int year, int month);

/// 日期选择事件
typedef void OnCalendarSelect(DateModel dateModel);

/// 取消选择
typedef void OnCalendarUnSelect(DateModel dateModel);

/// 多选超出指定范围
typedef void OnMultiSelectOutOfRange();

/// 多选超出限制个数
typedef void OnMultiSelectOutOfSize();

/// 可以创建自定义样式的item
typedef Widget DayWidgetBuilder(DateModel dateModel);

/// 是否可以点击，外部来进行判断，默认都可以点击
typedef bool CanClick(DateModel dateModel);

/// 可以自定义绘制每个Item，这种扩展性好一点，以后可以提供给外部进行自定义绘制
typedef void DrawDayWidget(DateModel dateModel, Canvas canvas, Size size);

/// 自定义顶部weekBar
typedef Widget WeekBarItemWidgetBuilder();
