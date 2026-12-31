import 'dart:collection';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_custom_calendar/cache_data.dart';
import 'package:flutter_custom_calendar/widget/month_view.dart';

import 'flutter_custom_calendar.dart';
import 'utils/LogUtil.dart';

/// 引入provider的状态管理，保存一些临时信息
///
/// 目前的情况：只需要获取状态，不需要监听rebuild
class CalendarProvider extends ChangeNotifier {
  /// 当前月视图的整体高度
  double totalHeight = 0;

  /// 被选中的日期,用于多选
  HashSet<DateModel> selectedDateList = HashSet();

  /// 当前选中的日期，用于单选
  DateModel? _selectDateModel;
  ItemContainerState? lastClickItemState;
  DateModel? _lastClickDateModel;

  /// 生成的int值，每次变化，都会刷新整个日历
  ValueNotifier<int> generation = new ValueNotifier(0);

  changeTotalHeight(double value) {
    totalHeight = value;
    notifyListeners();
  }

  DateModel? get lastClickDateModel => _lastClickDateModel; //保存最后点击的一个日期，用于周视图与月视图之间的切换和同步

  set lastClickDateModel(DateModel? value) {
    _lastClickDateModel = value;
  }

  DateModel? get selectDateModel => _selectDateModel;

  set selectDateModel(DateModel? value) {
    _selectDateModel = value;
    LogUtil.log(tag: this.runtimeType, message: "selectDateModel change:$selectDateModel");
  }

  /// 根据lastClickDateModel，去计算需要展示的星期视图的初始index
  int get weekPageIndex {
    //计算当前星期视图的index
    DateModel? dateModel = lastClickDateModel;
    DateTime firstWeek = configuration.weekList[0].getDateTime();
    int index = 0;
    for (int i = 0; i < configuration.weekList.length; i++) {
      DateTime nextWeek = firstWeek.add(Duration(days: 7));
      if (dateModel!.getDateTime().isBefore(nextWeek)) {
        index = i;
        break;
      } else {
        firstWeek = nextWeek;
        index++;
      }
    }

    return index;
  }

  //根据lastClickDateModel，去计算需要展示的月视图的index
  int get monthPageIndex {
    //计算当前月视图的index
    DateModel? dateModel = lastClickDateModel;
    int index = 0;
    for (int i = 0; i < configuration.monthList.length - 1; i++) {
      DateTime preMonth = configuration.monthList[i].getDateTime();
      DateTime nextMonth = configuration.monthList[i + 1].getDateTime();
      if (!dateModel!.getDateTime().isBefore(preMonth) && !dateModel.getDateTime().isAfter(nextMonth)) {
        index = i;
        break;
      } else {
        index++;
      }
    }

    return index;
  }

  late ValueNotifier<bool> expandStatus = ValueNotifier(false); //当前展开状态

  //配置类放这里，这样的话，所有子树，都可以拿到配置的信息
  final CalendarConfiguration configuration;

  CalendarProvider(this.configuration) : super();

  void initData({
    DateModel? selectDateModel,
    required double verticalSpacing,
  }) {
    LogUtil.log(tag: this.runtimeType, message: "CalendarProvider initData");

    //lastClickDateModel，默认是选中的item，如果为空的话，默认是当前的时间
    this.lastClickDateModel = selectDateModel ?? DateModel.fromDateTime(DateTime.now())
      ..isSelected = true;
    //初始化展示状态
    expandStatus.value = ![CalendarShowMode.OnlyWeek, CalendarShowMode.WeekAndMonth].contains(configuration.showMode);
    configuration.verticalSpacing = verticalSpacing;
  }

  updateBuilder(
    DayWidgetBuilder? dayWidgetBuilder,
    WeekBarItemWidgetBuilder? weekBarItemWidgetBuilder,
  ) {
    configuration.dayWidgetBuilder = dayWidgetBuilder;
    configuration.weekBarItemWidgetBuilder = weekBarItemWidgetBuilder;
  }

  //退出的时候，清除数据
  void clearData() {
    LogUtil.log(tag: this.runtimeType, message: "CalendarProvider clearData");
    CacheData.getInstance().clearData();
    selectedDateList.clear();
    selectDateModel = null;
  }
}
