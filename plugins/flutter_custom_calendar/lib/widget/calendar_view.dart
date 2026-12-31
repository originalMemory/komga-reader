import 'package:material_ui/material_ui.dart';
import 'package:flutter_custom_calendar/calendar_provider.dart';
import 'package:flutter_custom_calendar/constants/constants.dart';
import 'package:flutter_custom_calendar/controller.dart';
import 'package:flutter_custom_calendar/utils/LogUtil.dart';
import 'package:flutter_custom_calendar/utils/date_util.dart';
import 'package:flutter_custom_calendar/widget/month_view_pager.dart';
import 'package:flutter_custom_calendar/widget/week_view_pager.dart';
import 'package:flutter_custom_calendar/widget/year_view.dart';
import 'package:provider/provider.dart';

/// 暂时默认是周一开始的

//由于旧的代码关系。。所以现在需要抽出一个StatefulWidget放在StatelessWidget里面
class CalendarViewWidget extends StatefulWidget {
  //整体的背景设置
  final BoxDecoration? boxDecoration;

  //日历的padding和margin
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  //默认是屏幕宽度/7
  final double? itemWidth;
  final double? itemHeight;

  //日历item之间的竖直方向间距，默认10
  final double verticalSpacing;

  //自定义日历item
  final DayWidgetBuilder dayWidgetBuilder;
  final WeekBarItemWidgetBuilder weekBarItemWidgetBuilder;

  //控制器
  final CalendarController controller;

  CalendarViewWidget._({
    Key? key,
    required this.controller,
    this.dayWidgetBuilder = defaultCustomDayWidget,
    this.weekBarItemWidgetBuilder = defaultWeekBarWidget,
    this.boxDecoration,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.verticalSpacing = 10,
    this.itemWidth,
    this.itemHeight,
  }) : super(key: key);

  static Widget build({
    Key? key,
    required CalendarController controller,
    DayWidgetBuilder dayWidgetBuilder = defaultCustomDayWidget,
    WeekBarItemWidgetBuilder weekBarItemWidgetBuilder = defaultWeekBarWidget,
    BoxDecoration? boxDecoration,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    EdgeInsetsGeometry margin = EdgeInsets.zero,
    double verticalSpacing = 10,
    double? itemWidth,
    double? itemHeight,
  }) {
    return ChangeNotifierProvider<CalendarProvider>.value(
      value: controller.provider,
      child: CalendarViewWidget._(
        key: key,
        controller: controller,
        dayWidgetBuilder: dayWidgetBuilder,
        weekBarItemWidgetBuilder: weekBarItemWidgetBuilder,
        boxDecoration: boxDecoration,
        padding: padding,
        margin: margin,
        verticalSpacing: verticalSpacing,
        itemWidth: itemWidth,
        itemHeight: itemHeight,
      ),
    );
  }

  @override
  _CalendarViewWidgetState createState() => _CalendarViewWidgetState();
}

class _CalendarViewWidgetState extends State<CalendarViewWidget> {
  CalendarProvider get _provider => Provider.of<CalendarProvider>(context, listen: false);

  bool get _expand => _provider.expandStatus.value;
  double _totalHeight = 0.0;
  double _itemHeight = 0.0;

  @override
  void initState() {
    super.initState();
    _provider.initData(verticalSpacing: widget.verticalSpacing);
    var showMode = _provider.configuration.showMode;
    _itemHeight = widget.itemHeight ?? _getItemHeight();

    ///如果第一个页面可能展示是月视图，需要计算下初始化的高度
    if ([CalendarShowMode.OnlyMonth, CalendarShowMode.MonthAndWeek].contains(showMode)) {
      _totalHeight = _getMonthViewTotalHeight(_provider.configuration.nowYear, _provider.configuration.nowMonth);
    } else {
      _totalHeight = _itemHeight;
    }
    LogUtil.log(tag: runtimeType, message: 'totalHeight: $_totalHeight');

    //如果需要视图切换的话，才需要添加监听，不然不需要监听变化
    if ([CalendarShowMode.WeekAndMonth, CalendarShowMode.MonthAndWeek].contains(showMode)) {
      _provider.expandStatus.addListener(() {
        setState(() {
          if (_expand) {
            //周视图切换到月视图，需要计算下初始化的高度
            _totalHeight = _getMonthViewTotalHeight(_provider.configuration.nowYear, _provider.configuration.nowMonth);
            _provider.configuration.monthController?.jumpToPage(_provider.monthPageIndex);
          } else {
            //月视图切换到周视图
            _provider.configuration.weekController?.jumpToPage(_provider.weekPageIndex);
          }
        });
      });
    }

    if (showMode != CalendarShowMode.OnlyWeek) {
      widget.controller.addMonthChangeListener((year, month) {
        //月份切换的时候，如果高度发生变化的话，需要setState使高度整体自适应
        final newHeight = _getMonthViewTotalHeight(year, month);
        LogUtil.log(tag: this.runtimeType, message: "totalHeight:$_totalHeight,newHeight:$newHeight");
        if (_totalHeight != newHeight) {
          LogUtil.log(tag: this.runtimeType, message: "月份视图高度发生变化");
          setState(() {
            _totalHeight = newHeight;
          });
        }
      });
    }
  }

  /// 获取月视图总高度
  double _getMonthViewTotalHeight(int year, int month) {
    int lineCount = DateUtil.getMonthViewLineCount(year, month, _provider.configuration.offset);
    return _itemHeight * (lineCount) + widget.verticalSpacing * (lineCount - 1);
  }

  /// 获取item的大小
  double _getItemHeight() {
    final customSize = widget.itemWidth;
    if (customSize != null) {
      //如果指定了itemSize的大小，那就按照itemSize的大小去绘制
      return customSize;
    }
    final widgetsBinding = WidgetsBinding.instance;
    if (widgetsBinding == null) return 0.0;
    MediaQueryData mediaQueryData = MediaQueryData.fromWindow(widgetsBinding.window);
    if (mediaQueryData.orientation == Orientation.landscape) {
      return (mediaQueryData.size.height - widget.padding.vertical - widget.margin.vertical) / 7;
    } else {
      return (mediaQueryData.size.width - widget.padding.horizontal - widget.margin.horizontal) / 7;
    }
  }

  @override
  Widget build(BuildContext context) {
    LogUtil.log(tag: runtimeType, message: 'build');
    _provider.updateBuilder(widget.dayWidgetBuilder, widget.weekBarItemWidgetBuilder);
    final Widget child;
    if (_provider.configuration.showMode == CalendarShowMode.YearList) {
      child = YearView(itemHeight: _itemHeight, weekBarItemWidgetBuilder: widget.weekBarItemWidgetBuilder);
    } else {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          widget.weekBarItemWidgetBuilder(),
          AnimatedContainer(
            duration: Duration(milliseconds: 499),
            height: _expand ? _totalHeight : _itemHeight,
            child: _buildCalendarDetail(),
          ),
        ],
      );
    }
    var container = Container(
        //外部可以自定义背景设置
        decoration: widget.boxDecoration,
        padding: widget.padding,
        margin: widget.margin,
        child: Container(
          width: _itemHeight * 6,
          child: child,
        ),
      );
    return ChangeNotifierProvider<CalendarProvider>.value(
      value: widget.controller.provider,
      child: container,
    );
  }

  Widget _buildCalendarDetail() {
    switch (_provider.configuration.showMode) {
      case CalendarShowMode.OnlyMonth:
        return MonthViewPager(itemHeight: _itemHeight);
      case CalendarShowMode.OnlyWeek:
        return WeekViewPager(itemSize: _itemHeight);
      case CalendarShowMode.WeekAndMonth:
        return _expand ? MonthViewPager(itemHeight: _itemHeight) : WeekViewPager(itemSize: _itemHeight);
      case CalendarShowMode.MonthAndWeek:
        return _expand ? MonthViewPager(itemHeight: _itemHeight) : WeekViewPager(itemSize: _itemHeight);
      case CalendarShowMode.YearList:
        return Container();
    }
  }
}
